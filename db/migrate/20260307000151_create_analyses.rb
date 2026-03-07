class CreateAnalyses < ActiveRecord::Migration[8.1]
  def change
    create_table :analyses do |t|
      t.references :product, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :verdict
      t.string :verdict_color
      t.text :explanation
      t.decimal :current_price
      t.decimal :avg_price
      t.decimal :lowest_price
      t.decimal :highest_price
      t.string :status, null: false, default: "pending"

      t.timestamps
    end
  end
end
