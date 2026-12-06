class CreateGoogleCalendarConnections < ActiveRecord::Migration[8.1]
  def change
    create_table :google_calendar_connections do |t|
      t.references :user,
        null: false,
        foreign_key: true,
        index: { unique: true }
      t.string :google_account_email, null: false
      t.text :access_token, null: false
      t.text :refresh_token, null: false
      t.datetime :token_expires_at, null: false
      t.string :sync_token
      
      t.timestamps
    end
  end
end
