class CreateDocumentChunks < ActiveRecord::Migration[8.1]
  def change
    create_table :document_chunks do |t|
      t.text :content, null: false
      t.vector :embedding, limit: 1536, null: false
      t.text :heading_path
      t.integer :chunk_index
      t.jsonb :chunk_metadata
      t.references :document, null: false, foreign_key: true, index: true

      t.timestamps
    end

    add_index :document_chunks, :embedding, using: :hnsw, opclass: :vector_cosine_ops
  end
end
