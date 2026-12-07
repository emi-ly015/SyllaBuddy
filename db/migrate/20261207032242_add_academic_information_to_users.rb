class AddAcademicInformationToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :school, :string
    add_column :users, :major, :string
    add_column :users, :academic_year, :string
  end
end
