# frozen_string_literal: true

# DocumentChunk model for storing embedded text chunks
class DocumentChunk < ApplicationRecord
  include DocumentChunk::Searchable

  # Enable vector similarity search with Neighbor gem
  has_neighbors :embedding

  # Associations
  belongs_to :document

  # Delegations
  delegate :filename, to: :document, prefix: :source

  # Validations
  validates :content, presence: true
  validates :embedding, presence: true
  validate :embedding_dimensions

  # Scopes
  scope :by_document, ->(document) { where(document: document) }
  scope :by_filename, ->(filename) { joins(:document).where(documents: { filename: filename }) }
  scope :by_heading_path, ->(path) { where(heading_path: path) }
  scope :ordered, -> { joins(:document).order("documents.filename", :chunk_index) }

  private

  # Validate embedding dimensions
  def embedding_dimensions
    expected = RubyLLM.models.find(RubyLLM.config.default_embedding_model).max_output_tokens
    if embedding.present? && embedding.size != expected
      errors.add(:embedding, "must have #{expected} dimensions")
    end
  end
end
