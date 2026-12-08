class AddSubjectToCourses < ActiveRecord::Migration[8.1]
  def change
    add_column :courses, :subject, :string
  end
end
