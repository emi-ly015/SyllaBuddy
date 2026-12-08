class EnsureSubjectOnCourses < ActiveRecord::Migration[8.1]
  def change
    add_column :courses, :subject, :string unless column_exists?(:courses, :subject)
  end
end
