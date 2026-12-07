class CreateEnrollments < ActiveRecord::Migration[8.1]
  def change
    create_table :enrollments do |t|
      t.references :user, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.string :status, null: false, default: "current"

      t.timestamps
    end
    add_index :enrollments, %i[user_id course_id], unique: true
  end
end
