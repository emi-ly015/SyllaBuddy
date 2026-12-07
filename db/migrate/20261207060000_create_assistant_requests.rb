class CreateAssistantRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :assistant_requests do |t|
      t.references :user, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :status, null: false

      t.timestamps
    end
  end
end
