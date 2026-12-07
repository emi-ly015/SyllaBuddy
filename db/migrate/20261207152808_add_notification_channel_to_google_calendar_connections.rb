class AddNotificationChannelToGoogleCalendarConnections < ActiveRecord::Migration[8.1]
  def change
    add_column :google_calendar_connections, :channel_id, :string
    add_column :google_calendar_connections, :resource_id, :string
    add_column :google_calendar_connections, :channel_token, :string
    add_column :google_calendar_connections, :channel_expires_at, :datetime
    add_index :google_calendar_connections, :channel_id, unique: true
  end
end
