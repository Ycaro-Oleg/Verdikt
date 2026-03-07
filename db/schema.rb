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

ActiveRecord::Schema[8.1].define(version: 2026_03_07_000210) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "alerts", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.bigint "product_id", null: false
    t.decimal "target_price"
    t.datetime "triggered_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["product_id"], name: "index_alerts_on_product_id"
    t.index ["user_id"], name: "index_alerts_on_user_id"
  end

  create_table "analyses", force: :cascade do |t|
    t.decimal "avg_price"
    t.datetime "created_at", null: false
    t.decimal "current_price"
    t.text "explanation"
    t.decimal "highest_price"
    t.decimal "lowest_price"
    t.bigint "product_id", null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.string "verdict"
    t.string "verdict_color"
    t.index ["product_id"], name: "index_analyses_on_product_id"
    t.index ["user_id"], name: "index_analyses_on_user_id"
  end

  create_table "price_records", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "currency"
    t.decimal "price"
    t.bigint "product_id", null: false
    t.datetime "scraped_at"
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_price_records_on_product_id"
  end

  create_table "products", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "image_url"
    t.datetime "last_scraped_at"
    t.string "store"
    t.string "title"
    t.datetime "updated_at", null: false
    t.string "url"
  end

  create_table "users", force: :cascade do |t|
    t.integer "checks_used_this_month", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "plan", default: "free", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "stripe_customer_id"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "alerts", "products"
  add_foreign_key "alerts", "users"
  add_foreign_key "analyses", "products"
  add_foreign_key "analyses", "users"
  add_foreign_key "price_records", "products"
end
