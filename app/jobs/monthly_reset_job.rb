class MonthlyResetJob < ApplicationJob
  queue_as :default

  def perform
    User.where(plan: "free").update_all(checks_used_this_month: 0)
  end
end
