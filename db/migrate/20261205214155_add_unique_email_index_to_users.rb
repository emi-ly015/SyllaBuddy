class AddUniqueEmailIndexToUsers < ActiveRecord::Migration[8.1]
    def change
        add_index :users,
            "LOWER(email)",
            unique: true,
            name: "index_users_on_lower_email"
    end
end
