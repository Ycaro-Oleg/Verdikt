class Analysis < ApplicationRecord
  belongs_to :product
  belongs_to :user

  validates :status, inclusion: { in: %w[pending scraping analyzing complete failed] }

  def complete?
    status == "complete"
  end

  def pending?
    status == "pending"
  end
end
