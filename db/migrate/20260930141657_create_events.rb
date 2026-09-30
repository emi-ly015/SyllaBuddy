class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.string :event_name
      t.string :event_type
      t.datetime :event_time
      t.string :location
      t.string :notifications_enabled
      t.string :notification_type

      t.timestamps
    end
  end
end
