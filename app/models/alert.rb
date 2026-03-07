class Alert < ApplicationRecord
  belongs_to :user
  belongs_to :product

  scope :active, -> { where(active: true) }
  scope :triggered, -> { where.not(triggered_at: nil) }
end
