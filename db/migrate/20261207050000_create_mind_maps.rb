class CreateMindMaps < ActiveRecord::Migration[8.1]
  def change
    create_table :mind_maps do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.json :data, null: false, default: {}

      t.timestamps
    end
  end
end
