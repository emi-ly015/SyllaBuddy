class AddEndTimeToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :end_time, :datetime
  end
end
