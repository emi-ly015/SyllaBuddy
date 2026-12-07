class AddReviewFieldsToChatMessagesAndEvents < ActiveRecord::Migration[8.1]
  def change
    add_reference :chat_messages, :syllabus, foreign_key: true
    add_column :events, :confirmed, :boolean, null: false, default: false
  end
end
