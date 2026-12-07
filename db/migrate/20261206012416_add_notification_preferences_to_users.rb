class AddNotificationPreferencesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :tier, :string, default: 'free', null: 'false'
    add_column :users, :weekly_summaries_enabled, :boolean, default: false, null: false
    add_column :users, :message_email_notifications_enabled, :boolean, default: false, null: false
  end
end
