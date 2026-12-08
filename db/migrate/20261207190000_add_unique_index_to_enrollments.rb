class AddUniqueIndexToEnrollments < ActiveRecord::Migration[8.1]
    def up
      execute <<~SQL
        DELETE FROM enrollments
        WHERE id NOT IN (SELECT MIN(id) FROM enrollments GROUP BY user_id, course_id)
      SQL
      add_index :enrollments, [ :user_id, :course_id ], unique: true
    end
  
    def down
      remove_index :enrollments, [ :user_id, :course_id ]
    end
  end
  