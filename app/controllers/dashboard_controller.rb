class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    @analyses = current_user.analyses.includes(:product).order(created_at: :desc)
  end
end
