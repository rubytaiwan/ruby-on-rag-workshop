module MessagesHelper
  def default_model_display_name
    "Default: #{RubyLLM.models.find(RubyLLM.config.default_model).label}"
  end

  def tool_result_partial(message)
    name = message.respond_to?(:parent_tool_call) ? message.parent_tool_call&.name.to_s : ""
    partial_for(prefix: "messages/tool_results", name: name)
  end

  def tool_call_partial(tool_call)
    partial_for(prefix: "messages/tool_calls", name: tool_call.name.to_s)
  end

  # Get content preview for a source chunk
  # Returns the chunk preview or a deleted message if the chunk no longer exists
  def source_content_preview(source)
    chunk_id = source["chunk_id"] || source[:chunk_id]
    return nil unless chunk_id

    chunk = DocumentChunk.find_by(id: chunk_id)
    return nil unless chunk

    # Get a preview of the content (first 200 chars)
    preview = chunk.content[0, 200]
    preview += "..." if chunk.content.length > 200
    preview
  end

  # Get full content for a source chunk
  def source_content_full(source)
    chunk_id = source["chunk_id"] || source[:chunk_id]
    return nil unless chunk_id

    chunk = DocumentChunk.find_by(id: chunk_id)
    return nil unless chunk

    chunk.content
  end

  # Check if a source chunk still exists
  def source_chunk_exists?(source)
    chunk_id = source["chunk_id"] || source[:chunk_id]
    return false unless chunk_id

    DocumentChunk.exists?(chunk_id)
  end

  private

  def partial_for(prefix:, name:)
    normalized = name.to_s.underscore.tr("-", "_")
    if normalized.present? && lookup_context.exists?(normalized, [ prefix ], true)
      "#{prefix}/#{normalized}"
    else
      "#{prefix}/default"
    end
  end
end
