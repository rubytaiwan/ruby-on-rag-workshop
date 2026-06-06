# frozen_string_literal: true

# RAG tool that searches the knowledge base for relevant information
# The LLM will automatically call this tool when it needs information from the knowledge base
class DocumentSearch < RubyLLM::Tool
  description "Searches the knowledge base for information about #{RagConfig[:knowledge_base_domain]}. Use this tool when the user's question requires specific facts or details from the knowledge base."

  param :query, type: :string, desc: "The search query to find relevant documents in the knowledge base (keep it concise, under 200 characters)"
  param :top_k, type: :integer, desc: "Number of results to return (1-50, default from ENV)", required: false
  param :use_mmr, type: :boolean, desc: "Use Maximal Marginal Relevance for diverse results (reduces redundancy)", required: false

  def execute(query:, top_k: nil, use_mmr: nil)
    chunks = DocumentChunk.search(
      query,
      top_k: top_k&.to_i,
      similarity_threshold: RagConfig[:similarity_threshold],
      use_mmr: use_mmr
    )

    Thread.current[:last_search_chunks] = chunks
    return "No relevant documents found." if chunks.empty?

    DocumentChunk.format_for_llm(chunks)
  end
end
