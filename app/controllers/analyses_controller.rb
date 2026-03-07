class AnalysesController < ApplicationController
  before_action :authenticate_user!

  def create
    url = params[:url]&.strip

    if url.blank? || !url.match?(%r{\Ahttps?://}i)
      redirect_to root_path, alert: "Please paste a valid product URL."
      return
    end

    product = Product.find_or_initialize_by(url: url)
    product.store ||= URI.parse(url).host&.sub(/\Awww\./, "")
    product.save!

    analysis = current_user.analyses.create!(product: product, status: "pending")

    ProductScrapeJob.perform_later(analysis.id)

    redirect_to analysis_path(analysis)
  end

  def show
    @analysis = Analysis.find(params[:id])
    @product = @analysis.product

    respond_to do |format|
      format.html
      format.turbo_stream
    end
  end
end
