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

ActiveRecord::Schema[8.1].define(version: 2026_12_08_022754) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "assistant_requests", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "kind", null: false
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_assistant_requests_on_user_id"
  end

  create_table "chat_messages", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "sender"
    t.text "content"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "syllabus_id"
    t.string "status", default: "pending", null: false
    t.index ["syllabus_id"], name: "index_chat_messages_on_syllabus_id"
    t.index ["user_id"], name: "index_chat_messages_on_user_id"
  end

  create_table "comments", force: :cascade do |t|
    t.integer "post_id", null: false
    t.integer "user_id", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id"], name: "index_comments_on_post_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "courses", force: :cascade do |t|
    t.string "course_name"
    t.string "course_code"
    t.string "semester"
    t.string "timings"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "subject"
  end

  create_table "enrollments", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "course_id", null: false
    t.string "status", default: "current"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "timings"
    t.index ["course_id"], name: "index_enrollments_on_course_id"
    t.index ["user_id", "course_id"], name: "index_enrollments_on_user_id_and_course_id", unique: true
    t.index ["user_id"], name: "index_enrollments_on_user_id"
  end

  create_table "events", force: :cascade do |t|
    t.string "event_name"
    t.string "event_type"
    t.datetime "event_time"
    t.string "location"
    t.boolean "notifications_enabled", default: false, null: false
    t.string "notification_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.string "status", default: "active", null: false
    t.string "google_calendar_event_id"
    t.datetime "end_time"
    t.integer "syllabus_id"
    t.integer "course_id"
    t.boolean "confirmed", default: false, null: false
    t.index ["course_id"], name: "index_events_on_course_id"
    t.index ["syllabus_id"], name: "index_events_on_syllabus_id"
    t.index ["user_id", "google_calendar_event_id"], name: "index_events_on_user_id_and_google_calendar_event_id", unique: true
    t.index ["user_id"], name: "index_events_on_user_id"
  end

  create_table "friends", force: :cascade do |t|
    t.integer "user_id"
    t.integer "friend_id"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "google_calendar_connections", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "google_account_email", null: false
    t.text "access_token", null: false
    t.text "refresh_token", null: false
    t.datetime "token_expires_at", null: false
    t.string "sync_token"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "channel_id"
    t.string "resource_id"
    t.string "channel_token"
    t.datetime "channel_expires_at"
    t.index ["channel_id"], name: "index_google_calendar_connections_on_channel_id", unique: true
    t.index ["user_id"], name: "index_google_calendar_connections_on_user_id", unique: true
  end

  create_table "meeting_invitations", force: :cascade do |t|
    t.integer "event_id", null: false
    t.integer "sender_id", null: false
    t.integer "recipient_id", null: false
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "recipient_id"], name: "index_meeting_invitations_on_event_id_and_recipient_id", unique: true
    t.index ["event_id"], name: "index_meeting_invitations_on_event_id"
    t.index ["recipient_id"], name: "index_meeting_invitations_on_recipient_id"
    t.index ["sender_id"], name: "index_meeting_invitations_on_sender_id"
  end

  create_table "mind_maps", force: :cascade do |t|
    t.integer "user_id", null: false
    t.json "data", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_mind_maps_on_user_id", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "notification_type", null: false
    t.string "status", default: "pending", null: false
    t.datetime "sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "event_id"
    t.datetime "scheduled_event_time"
    t.date "summary_week_start"
    t.bigint "message_id"
    t.index ["user_id", "notification_type", "event_id", "scheduled_event_time"], name: "index_notifications_on_event_occurrence", unique: true
    t.index ["user_id", "notification_type", "message_id"], name: "index_notifications_on_private_message", unique: true
    t.index ["user_id", "notification_type", "summary_week_start"], name: "index_notifications_on_summary_week", unique: true
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "posts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title"
    t.string "post_type"
    t.text "content"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "visibility"
    t.index ["user_id"], name: "index_posts_on_user_id"
  end

  create_table "private_messages", force: :cascade do |t|
    t.integer "sender_id", null: false
    t.integer "recipient_id", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipient_id"], name: "index_private_messages_on_recipient_id"
    t.index ["sender_id"], name: "index_private_messages_on_sender_id"
  end

  create_table "saved_projects", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.string "skills"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_saved_projects_on_user_id"
  end

  create_table "syllabi", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "course_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status", default: "processing", null: false
    t.text "error_message"
    t.index ["course_id"], name: "index_syllabi_on_course_id"
    t.index ["user_id"], name: "index_syllabi_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.datetime "date"
    t.string "email"
    t.string "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "encrypted_password"
    t.string "provider"
    t.string "uid"
    t.string "tier", default: "free", null: false
    t.boolean "weekly_summaries_enabled", default: false, null: false
    t.boolean "message_email_notifications_enabled", default: false, null: false
    t.string "school"
    t.string "major"
    t.string "academic_year"
    t.index "LOWER(email)", name: "index_users_on_lower_email", unique: true
    t.index ["provider", "uid"], name: "index_users_on_provider_and_uid", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "assistant_requests", "users"
  add_foreign_key "chat_messages", "syllabi"
  add_foreign_key "chat_messages", "users"
  add_foreign_key "comments", "posts"
  add_foreign_key "comments", "users"
  add_foreign_key "enrollments", "courses"
  add_foreign_key "enrollments", "users"
  add_foreign_key "events", "courses"
  add_foreign_key "events", "syllabi"
  add_foreign_key "events", "users"
  add_foreign_key "google_calendar_connections", "users"
  add_foreign_key "meeting_invitations", "events"
  add_foreign_key "meeting_invitations", "users", column: "recipient_id"
  add_foreign_key "meeting_invitations", "users", column: "sender_id"
  add_foreign_key "mind_maps", "users"
  add_foreign_key "notifications", "users"
  add_foreign_key "posts", "users"
  add_foreign_key "private_messages", "users", column: "recipient_id"
  add_foreign_key "private_messages", "users", column: "sender_id"
  add_foreign_key "saved_projects", "users"
  add_foreign_key "syllabi", "courses"
  add_foreign_key "syllabi", "users"
end
