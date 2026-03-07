class Product < ApplicationRecord
  has_many :price_records, dependent: :destroy
  has_many :analyses, dependent: :destroy
  has_many :alerts, dependent: :destroy

  validates :url, presence: true
end
