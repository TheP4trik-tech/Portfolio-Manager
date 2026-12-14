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

ActiveRecord::Schema[8.1].define(version: 2026_12_14_170000) do
  create_table "api_credentials", force: :cascade do |t|
    t.string "api_id"
    t.string "api_key"
    t.datetime "created_at", null: false
    t.string "provider"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.boolean "error_sent", default: false
    t.index ["user_id"], name: "index_api_credentials_on_user_id"
  end

  create_table "cash_snapshots", force: :cascade do |t|
    t.decimal "available_cash"
    t.datetime "created_at", null: false
    t.string "currency"
    t.decimal "profit_loss"
    t.decimal "total_balance"
    t.decimal "total_investments"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_cash_snapshots_on_user_id"
  end

  create_table "stock_analyses", force: :cascade do |t|
    t.integer "stock_snapshot_id", null: false
    t.string "status", default: "pending", null: false
    t.json "sections", null: false
    t.json "result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stock_snapshot_id"], name: "index_stock_analyses_on_stock_snapshot_id"
  end

  create_table "stock_snapshots", force: :cascade do |t|
    t.integer "user_id", null: false
    t.decimal "total_value", precision: 10, scale: 2, null: false
    t.string "currency", null: false
    t.string "stock_broker", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_stock_snapshots_on_user_id"
  end

  create_table "stocks", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "price", precision: 10, scale: 2, null: false
    t.string "currency", null: false
    t.integer "instrument_id", null: false
    t.string "icon_uri"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "stock_snapshot_id", null: false
    t.decimal "invested_amount"
    t.decimal "units"
    t.index ["stock_snapshot_id"], name: "index_stocks_on_stock_snapshot_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email"
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.boolean "error_mail_accepted", default: true
    t.boolean "daily_mail_accepted", default: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "api_credentials", "users"
  add_foreign_key "cash_snapshots", "users"
  add_foreign_key "stock_analyses", "stock_snapshots"
  add_foreign_key "stock_snapshots", "users"
  add_foreign_key "stocks", "stock_snapshots"
end
