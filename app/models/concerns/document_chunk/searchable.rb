# frozen_string_literal: true

module DocumentChunk::Searchable
  extend ActiveSupport::Concern

  class_methods do
    def search(query, top_k: nil, similarity_threshold: nil, use_mmr: nil, mmr_lambda: nil, mmr_fetch_k: nil)
      top_k = (top_k || RagConfig[:top_k_results]).to_i
      similarity_threshold = (similarity_threshold || RagConfig[:similarity_threshold]).to_f
      use_mmr = use_mmr.nil? ? RagConfig[:use_mmr] : use_mmr
      mmr_lambda = (mmr_lambda || RagConfig[:mmr_lambda]).to_f
      mmr_fetch_k = (mmr_fetch_k || RagConfig[:mmr_fetch_k]).to_i

      query_embedding = RubyLLM.embed(query, model: RubyLLM.config.default_embedding_model).vectors

      if use_mmr
        retrieve_with_mmr(query_embedding, top_k:, similarity_threshold:, mmr_lambda:, mmr_fetch_k:)
      else
        retrieve_direct(query_embedding, top_k:, similarity_threshold:)
      end
    end

    def format_for_llm(chunks)
      return "No relevant documents found." if chunks.blank?

      chunks.each_with_index.map do |chunk, i|
        heading = chunk[:heading_path].to_s.strip
        part = "[Source #{i + 1}]\nFile: #{chunk[:source_file]}\n"
        part += "Section: #{heading}\n" if heading.present?
        part += "Relevance: #{format('%.2f', chunk[:similarity_score])}\n\nContent:\n#{chunk[:content]}"
        part
      end.join("\n\n---\n\n")
    end

    def extract_sources(chunks)
      chunks.uniq { |chunk| chunk[:chunk_id] }.map do |chunk|
        {
          chunk_id: chunk[:chunk_id],
          document_id: chunk[:document_id],
          filename: chunk[:source_file],
          heading: chunk[:heading_path],
          relevance_score: chunk[:similarity_score].round(3)
        }
      end
    end

    private

    def retrieve_direct(query_embedding, top_k:, similarity_threshold:)
      nearest_neighbors(:embedding, query_embedding, distance: "cosine")
        .limit(top_k)
        .filter_map do |chunk|
          score = cosine_similarity(query_embedding, chunk.embedding)
          chunk_to_hash(chunk, score) if score >= similarity_threshold
        end
    end

    def retrieve_with_mmr(query_embedding, top_k:, similarity_threshold:, mmr_lambda:, mmr_fetch_k:)
      candidates_raw = nearest_neighbors(:embedding, query_embedding, distance: "cosine").limit(mmr_fetch_k)
      return [] if candidates_raw.empty?

      candidates = []
      query_similarities = []
      embeddings = []

      candidates_raw.each do |chunk|
        next if chunk.embedding.nil?

        score = cosine_similarity(query_embedding, chunk.embedding)
        next if score < similarity_threshold

        candidates << chunk_to_hash(chunk, score)
        query_similarities << score
        embeddings << chunk.embedding
      end

      return [] if candidates.empty?

      apply_mmr_selection(candidates, query_similarities, embeddings, top_k:, mmr_lambda:)
    end

    def apply_mmr_selection(candidates, query_similarities, embeddings, top_k:, mmr_lambda:)
      similarity_matrix = compute_similarity_matrix(embeddings)
      selected_indices = []
      remaining_indices = (0...candidates.size).to_a

      first_idx = query_similarities.each_with_index.max_by { |score, _| score }[1]
      selected_indices << first_idx
      remaining_indices.delete(first_idx)

      target_k = [ top_k, candidates.size ].min

      while selected_indices.size < target_k && remaining_indices.any?
        best_idx = remaining_indices.max_by do |idx|
          max_sim_to_selected = selected_indices.map { |sel_idx| similarity_matrix[idx][sel_idx] }.max
          (mmr_lambda * query_similarities[idx]) - ((1 - mmr_lambda) * max_sim_to_selected)
        end

        selected_indices << best_idx
        remaining_indices.delete(best_idx)
      end

      selected_indices.map { |idx| candidates[idx] }
    end

    def compute_similarity_matrix(embeddings)
      n = embeddings.size
      Array.new(n) do |i|
        Array.new(n) do |j|
          i == j ? 0.0 : cosine_similarity(embeddings[i], embeddings[j])
        end
      end
    end

    def cosine_similarity(vec1, vec2)
      return 0.0 if vec1.nil? || vec2.nil? || vec1.empty? || vec2.empty?

      dot_product = vec1.zip(vec2).sum { |a, b| a * b }
      magnitude1 = Math.sqrt(vec1.sum { |x| x**2 })
      magnitude2 = Math.sqrt(vec2.sum { |x| x**2 })

      return 0.0 if magnitude1.zero? || magnitude2.zero?

      dot_product / (magnitude1 * magnitude2)
    end

    def chunk_to_hash(chunk, score)
      {
        chunk_id: chunk.id,
        document_id: chunk.document_id,
        content: chunk.content,
        source_file: chunk.source_filename,
        heading_path: chunk.heading_path,
        chunk_index: chunk.chunk_index,
        similarity_score: score,
        chunk_metadata: chunk.chunk_metadata
      }
    end
  end
end
