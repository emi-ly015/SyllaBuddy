class AddStatusToSyllabi < ActiveRecord::Migration[8.1]
  def change
    add_column :syllabi, :status, :string, null: false, default: "processing"
  end
end
