class AddSubscriptionTierToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :subscription_tier, :string, null: false, default: "free"
  end
end
