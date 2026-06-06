# frozen_string_literal: true

class IndexDocumentJob < ApplicationJob
  queue_as :default

  def perform(document_id)
    document = Document.find_by(id: document_id)

    unless document
      Rails.logger.error("Document not found: #{document_id}")
      return
    end

    Rails.logger.info("Starting indexing for document: #{document.filename} (ID: #{document_id})")
    document.index!
  rescue StandardError => e
    Rails.logger.error("Failed to index document #{document_id}: #{e.message}")
    Rails.logger.error(e.backtrace.first(10).join("\n"))
    document&.update!(status: :failed)
    raise
  end
end
