# frozen_string_literal: true

module Document::Embeddable
  extend ActiveSupport::Concern

  private

  def embed_chunks(chunks)
    return [] if chunks.blank?

    embedding_model = RubyLLM.config.default_embedding_model
    expected_dimensions = RubyLLM.models.find(embedding_model).max_output_tokens
    texts = chunks.map { |chunk| chunk[:content] }
    embeddings = generate_embeddings_batch(texts)

    chunks.each_with_index do |chunk, index|
      embedding = embeddings[index]
      if embedding.blank? || !embedding.is_a?(Array) || embedding.size != expected_dimensions
        Rails.logger.error("Invalid embedding for chunk #{index}: size=#{embedding&.size || 0}")
        chunk[:embedding] = nil
      else
        chunk[:embedding] = embedding
      end
    end

    chunks
  end

  def generate_embeddings_batch(texts)
    batch_size = RagConfig[:embedding_batch_size]
    embedding_model = RubyLLM.config.default_embedding_model
    embeddings = []
    total_batches = (texts.size.to_f / batch_size).ceil

    Rails.logger.info("Generating embeddings for #{texts.size} texts in #{total_batches} batches...")

    texts.each_slice(batch_size).with_index do |batch, index|
      Rails.logger.info("Processing batch #{index + 1}/#{total_batches} (#{embeddings.size}/#{texts.size} completed)")

      batch.each_with_index do |text, batch_index|
        current_index = (index * batch_size) + batch_index + 1
        embeddings << generate_embedding(text, embedding_model)

        if current_index % 10 == 0 || current_index == texts.size
          Rails.logger.info("Processed #{current_index}/#{texts.size} chunks")
        end
      end
    end

    Rails.logger.info("Successfully generated #{embeddings.size} embeddings")
    embeddings
  end

  def generate_embedding(text, embedding_model)
    return [] if text.blank?

    RubyLLM.embed(text, model: embedding_model).vectors
  rescue StandardError => e
    Rails.logger.error("Failed to generate embedding: #{e.message}")
    raise
  end
end
