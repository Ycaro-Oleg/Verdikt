module Paywall
  extend ActiveSupport::Concern

  FREE_MONTHLY_LIMIT = 5

  private

  def check_analysis_limit!
    return if current_user.pro?

    if current_user.checks_used_this_month >= FREE_MONTHLY_LIMIT
      redirect_to pricing_path, alert: "You've used all #{FREE_MONTHLY_LIMIT} free analyses this month. Upgrade to Pro for unlimited."
    end
  end

  def increment_usage!
    current_user.increment!(:checks_used_this_month)
  end
end
