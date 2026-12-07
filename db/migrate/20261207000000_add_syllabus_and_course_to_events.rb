class AddSyllabusAndCourseToEvents < ActiveRecord::Migration[8.1]
  def change
    add_reference :events, :syllabus, foreign_key: true
    add_reference :events, :course, foreign_key: true
  end
end
