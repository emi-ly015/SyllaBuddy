class AddGoogleCalendarEventIdToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :google_calendar_event_id, :string

    add_index :events, [ :user_id, :google_calendar_event_id ], unique: true
  end
end
