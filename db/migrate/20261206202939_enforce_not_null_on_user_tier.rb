class EnforceNotNullOnUserTier < ActiveRecord::Migration[8.1]
  def change
    change_column_null :users, :tier, false, "free"
  end
end
