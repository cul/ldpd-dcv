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

ActiveRecord::Schema[8.1].define(version: 2026_12_04_000001) do
  create_table "bookmarks", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "user_type"
    t.string "document_id"
    t.string "document_type"
    t.binary "title"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["document_id"], name: "index_bookmarks_on_document_id"
    t.index ["user_id"], name: "index_bookmarks_on_user_id"
  end

  create_table "searches", force: :cascade do |t|
    t.binary "query_params"
    t.integer "user_id"
    t.string "user_type"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["user_id"], name: "index_searches_on_user_id"
  end

  create_table "subsite_pages", force: :cascade do |t|
    t.integer "subsite_id", null: false
    t.string "slug", null: false
    t.json "title_translations", default: {}, null: false
    t.json "body_translations", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "layout", default: "standard", null: false
    t.index ["subsite_id", "slug"], name: "index_subsite_pages_on_subsite_id_and_slug", unique: true
    t.index ["subsite_id"], name: "index_subsite_pages_on_subsite_id"
  end

  create_table "subsites", force: :cascade do |t|
    t.string "key", null: false
    t.json "title_translations", default: {}, null: false
    t.json "description_translations", default: {}, null: false
    t.json "search_filters", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "home_page_id"
    t.json "supported_locales", default: [], null: false
    t.index ["home_page_id"], name: "index_subsites_on_home_page_id"
    t.index ["key"], name: "index_subsites_on_key", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "guest", default: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "subsite_pages", "subsites"
  add_foreign_key "subsites", "subsite_pages", column: "home_page_id", on_delete: :nullify
end
