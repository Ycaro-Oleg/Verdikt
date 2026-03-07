class CreateAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :alerts do |t|
      t.references :user, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.decimal :target_price
      t.datetime :triggered_at
      t.boolean :active, null: false, default: true

      t.timestamps
    end
  end
end
