# Reference implementation of the default RubyLLM streaming job pattern.
# Not used in any feature — see ChatWithDocResponseJob for the RAG-enabled version.
class ChatResponseJob < ApplicationJob
  queue_as :high_priority

  def perform(chat_id, content)
    chat = Chat.find(chat_id)

    chat.ask(content) do |chunk|
      if chunk.content && !chunk.content.empty?
        message = chat.messages.last
        message.broadcast_append_chunk(chunk.content)
      end
    end
  end
end
