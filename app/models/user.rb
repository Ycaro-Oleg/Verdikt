class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :analyses, dependent: :destroy
  has_many :alerts, dependent: :destroy

  def pro?
    plan == "pro"
  end

  def free?
    plan == "free"
  end
end
