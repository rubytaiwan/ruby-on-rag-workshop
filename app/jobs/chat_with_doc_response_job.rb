# frozen_string_literal: true

class ChatWithDocResponseJob < ApplicationJob
  SearchResultInfo = Data.define(:context, :max_score, :chunks, :tool_available)

  queue_as :high_priority

  def perform(chat_id, content)
    search_result_info = build_search_context(content)

    agent = ChatWithDocAgent.new(
      chat: Chat.find(chat_id),
      search_result_info: search_result_info
    )

    agent.ask(content) do |chunk|
      if chunk.content && !chunk.content.empty?
        message = agent.chat.messages.last
        message.broadcast_append_chunk(chunk.content)
      end
    end

    save_sources(agent.chat, search_result_info)
  rescue StandardError => e
    Rails.logger.error("ChatWithDocResponseJob failed: #{e.message}")
    Rails.logger.error(e.backtrace.first(10).join("\n"))
    Chat.find_by(id: chat_id)&.messages&.create!(
      role: :assistant,
      content: "Sorry, something went wrong while processing your request. Please try again, or contact your administrator."
    )
    raise
  end

  private

  def build_search_context(content)
    chunks = DocumentChunk.search(
      content,
      top_k: RagConfig[:top_k_results],
      similarity_threshold: RagConfig[:similarity_threshold],
      use_mmr: RagConfig[:use_mmr]
    )

    if chunks.empty?
      return SearchResultInfo.new(context: nil, max_score: nil, chunks: [], tool_available: true)
    end

    max_score = chunks.map { |c| c[:similarity_score] }.max
    threshold = RagConfig[:tool_trigger_threshold]

    SearchResultInfo.new(
      context: DocumentChunk.format_for_llm(chunks),
      max_score: max_score,
      chunks: chunks,
      tool_available: max_score < threshold
    )
  end

  def save_sources(chat, search_result_info)
    assistant_message = chat.messages.where(role: :assistant).last
    return unless assistant_message

    all_chunks = search_result_info.chunks.dup

    tool_chunks = Thread.current[:last_search_chunks]
    if tool_chunks.present?
      all_chunks.concat(tool_chunks)
      Thread.current[:last_search_chunks] = nil
    end

    if all_chunks.present?
      assistant_message.update!(sources: DocumentChunk.extract_sources(all_chunks))
    else
      assistant_message.touch
    end
  end
end
