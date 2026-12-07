class AddEventReminderTrackingToNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :notifications, :event_id, :bigint
    add_column :notifications, :scheduled_event_time, :datetime

    add_index :notifications,
      [ :user_id, :notification_type, :event_id, :scheduled_event_time ],
      unique: true,
      name: "index_notifications_on_event_occurrence"
  end
end
