class UpdateEventNotificationAttributes < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE events
      SET notifications_enabled = CASE
        WHEN LOWER(TRIM(notifications_enabled))
          IN ('true', 't', '1', 'yes', 'on')
        THEN '1'
        ELSE '0'
      END
    SQL

    change_column :events, :notifications_enabled, :boolean, default: false, null: false

    add_column :events, :status, :string, default: 'active', null: false
  end

  def down
    remove_column :events, :status

    change_column :events, :notifications_enabled, :string, default: nil, null: true
  end
end
