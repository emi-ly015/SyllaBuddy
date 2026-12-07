class AddWeeklySummaryTrackingToNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :notifications, :summary_week_start, :dates

    add_index :notifications,
      [ :user_id, :notification_type, :summary_week_start ],
      unique: true,
      name: "index_notifications_on_summary_week"
  end
end
