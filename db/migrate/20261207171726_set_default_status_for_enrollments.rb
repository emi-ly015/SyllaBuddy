class SetDefaultStatusForEnrollments < ActiveRecord::Migration[8.1]
  def change
    change_column_default :enrollments, :status, from: nil, to: "current"
  end
end
