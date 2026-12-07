class CreateMeetingInvitations < ActiveRecord::Migration[8.1]
  def change
      create_table :meeting_invitations do |t|
          t.references :event, null: false, foreign_key: true
          t.references :sender, null: false, foreign_key: { to_table: :users }
          t.references :recipient, null: false, foreign_key: { to_table: :users }
          t.string :status, null: false, default: "pending"

          t.timestamps
      end

      add_index :meeting_invitations, [ :event_id, :recipient_id ], unique: true
  end
end
