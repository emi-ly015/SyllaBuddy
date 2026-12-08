class CreateSavedProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :saved_projects do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.string :skills

      t.timestamps
    end
  end
end
