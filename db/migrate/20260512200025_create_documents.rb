class CreateDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :documents do |t|
      t.string :filename, limit: 255, null: false, index: { unique: true }
      t.string :file_hash, limit: 64, null: false
      t.string :status, null: false, default: "created"
      t.string :language, null: false
      t.datetime :indexed_at

      t.timestamps
    end
  end
end
