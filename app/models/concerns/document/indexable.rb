# frozen_string_literal: true

module Document::Indexable
  extend ActiveSupport::Concern

  include Document::Chunkable
  include Document::Embeddable

  def index!
    update!(status: :indexing)

    unless file.attached?
      Rails.logger.error("No file attached for document: #{filename}")
      update!(status: :failed)
      return
    end

    content = file.download.force_encoding("UTF-8")
    document_chunks.destroy_all

    chunks = chunk_document(content, filename)
    Rails.logger.info("Chunked #{filename}: #{chunks.size} chunks (language: #{language})")

    embed_chunks(chunks).each do |chunk|
      document_chunks.create!(
        content: chunk[:content],
        embedding: chunk[:embedding],
        heading_path: chunk[:heading_path],
        chunk_index: chunk[:chunk_index],
        chunk_metadata: chunk[:metadata]
      )
    end

    mark_indexed!
    Rails.logger.info("Successfully indexed #{filename}: #{chunks.size} chunks")
  end
end
