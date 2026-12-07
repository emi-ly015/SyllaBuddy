class AddPrivateMessageTrackingToNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :notifications, :message_id, :bigint

    add_index :notifications,
      [ :user_id, :notification_type, :message_id ],
      unique: true,
      name: "index_notifications_on_private_message"
  end
end
