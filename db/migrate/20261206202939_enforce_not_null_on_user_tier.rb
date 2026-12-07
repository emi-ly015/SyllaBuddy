class EnforceNotNullOnUserTier < ActiveRecord::Migration[8.1]
  def change
    # add missing tiers with the default Free plan before enforcing not null
    change_column_null :users, :tier, false, "free"
  end
end
