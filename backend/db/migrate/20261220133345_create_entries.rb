class CreateEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :entries do |t|
      t.references :source, null: false, foreign_key: true, index: false
      t.string :kind, null: false
      t.string :external_id, null: false
      t.string :title, null: false
      t.string :url, limit: 2048
      t.text :summary
      t.string :thumbnail_url, limit: 2048
      t.datetime :published_at, null: false

      t.timestamps

      # 先頭が source_id なので、外部キー用のインデックスも兼ねる
      t.index [ :source_id, :external_id ], unique: true
      t.index :published_at
    end
  end
end
