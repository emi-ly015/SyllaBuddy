class AddErrorMessageToSyllabi < ActiveRecord::Migration[8.1]
  def change
    add_column :syllabi, :error_message, :text
  end
end
