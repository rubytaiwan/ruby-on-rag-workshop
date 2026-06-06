# frozen_string_literal: true

# Document model for tracking document metadata and status
class Document < ApplicationRecord
  # Supported languages for document processing
  SUPPORTED_LANGUAGES = {
    "zh" => "Chinese (Traditional/Simplified)",
    "en" => "English",
    "ja" => "Japanese",
    "ko" => "Korean",
    "es" => "Spanish",
    "fr" => "French",
    "de" => "German"
  }.freeze

  # Broadcasts for real-time updates
  # Customize broadcast behavior to update table rows
  after_update_commit -> {
    # Reload to ensure associations (especially document_chunks) are fresh
    reload
    broadcast_replace_to(
      "documents",
      target: "document_#{id}",
      partial: "documents/document",
      locals: { document: self }
    )

    # Also broadcast updated statistics
    broadcast_replace_to(
      "documents",
      target: "document-stats",
      partial: "documents/stats",
      locals: { stats: Document.get_statistics }
    )
  }

  # Status enum
  enum :status, {
    created: "created",
    indexing: "indexing",
    indexed: "indexed",
    failed: "failed"
  }, default: :created

  include Document::Indexable

  # Associations
  has_many :document_chunks, dependent: :destroy
  has_one_attached :file

  # Validations
  validates :filename, presence: true, uniqueness: true, length: { maximum: 255 }
  validates :file_hash, presence: true, length: { is: 64 }
  validates :status, presence: true
  validates :language, presence: true, inclusion: { in: SUPPORTED_LANGUAGES.keys }

  # Set default language from environment variable
  after_initialize :set_default_language, if: :new_record?

  private

  def set_default_language
    self.language ||= RagConfig[:default_document_language]
  end

  public

  # Scopes
  scope :indexed_docs, -> { where(status: :indexed) }
  scope :pending_docs, -> { where(status: :created) }
  scope :failed_docs, -> { where(status: :failed) }

  # Mark document as indexed
  def mark_indexed!
    update!(status: :indexed, indexed_at: Time.current)
  end

  # Class method to get statistics
  def self.get_statistics
    {
      total_documents: count,
      total_chunks: DocumentChunk.count,
      indexed_count: indexed.count,
      indexing_count: indexing.count,
      created_count: created.count,
      failed_count: failed.count
    }
  end
end
