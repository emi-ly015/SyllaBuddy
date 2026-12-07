class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: true
      t.string :notification_type, null: false
      t.string :status, default: 'pending', null: false
      t.datetime :sent_at

      t.timestamps
    end
  end
end
