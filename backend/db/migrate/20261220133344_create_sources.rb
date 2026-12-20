class CreateSources < ActiveRecord::Migration[8.1]
  def change
    create_table :sources do |t|
      t.string :key, null: false
      t.string :name, null: false
      t.string :kind, null: false
      t.string :category, null: false
      t.json :config
      t.string :icon_url
      t.boolean :enabled, null: false, default: true

      t.timestamps
    end
    add_index :sources, :key, unique: true
  end
end
