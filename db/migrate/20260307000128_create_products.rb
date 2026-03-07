class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :url
      t.string :title
      t.string :store
      t.string :image_url
      t.datetime :last_scraped_at

      t.timestamps
    end
  end
end
