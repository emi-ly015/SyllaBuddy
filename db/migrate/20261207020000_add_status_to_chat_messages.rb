class AddStatusToChatMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :chat_messages, :status, :string, null: false, default: "pending"
  end
end
