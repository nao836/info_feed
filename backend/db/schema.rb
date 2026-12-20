# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_20_140716) do
  create_table "entries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "source_id", null: false
    t.string "kind", null: false
    t.string "external_id", null: false
    t.string "title", null: false
    t.string "url", limit: 2048
    t.text "summary"
    t.string "thumbnail_url", limit: 2048
    t.datetime "published_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published_at", "id"], name: "index_entries_on_published_at_and_id"
    t.index ["source_id", "external_id"], name: "index_entries_on_source_id_and_external_id", unique: true
  end

  create_table "job_postings", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "entry_id", null: false
    t.string "company_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["entry_id"], name: "index_job_postings_on_entry_id", unique: true
  end

  create_table "sources", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "key", null: false
    t.string "name", null: false
    t.string "kind", null: false
    t.string "category", null: false
    t.json "config"
    t.string "icon_url"
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_sources_on_key", unique: true
  end

  add_foreign_key "entries", "sources"
  add_foreign_key "job_postings", "entries"
end
