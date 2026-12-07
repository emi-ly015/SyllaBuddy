class AddTimingsToEnrollments < ActiveRecord::Migration[8.1]
    def up
      add_column :enrollments, :timings, :string
      execute "UPDATE enrollments SET timings = (SELECT timings FROM courses WHERE courses.id = enrollments.course_id)"
    end
  
    def down
      remove_column :enrollments, :timings
    end
  end