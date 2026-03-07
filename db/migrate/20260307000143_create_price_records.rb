class CreatePriceRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :price_records do |t|
      t.references :product, null: false, foreign_key: true
      t.decimal :price
      t.string :currency
      t.datetime :scraped_at

      t.timestamps
    end
  end
end
