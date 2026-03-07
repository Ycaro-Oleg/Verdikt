class ProductScrapeJob < ApplicationJob
  queue_as :scraping

  retry_on ScraperService::ScrapeError, wait: 30.seconds, attempts: 3

  def perform(analysis_id)
    analysis = Analysis.find(analysis_id)
    analysis.update!(status: "scraping")

    # 1. Scrape the URL
    html = ScraperService.new(analysis.product.url).call

    # 2. Parse the HTML
    parsed = ProductParserService.new(html, analysis.product.url).call

    # 3. Update the product
    product = analysis.product
    product.update!(
      title: parsed[:title] || product.title || "Unknown Product",
      store: parsed[:store],
      image_url: parsed[:image_url],
      last_scraped_at: Time.current
    )

    # 4. Create price record if price was found
    if parsed[:price]
      product.price_records.create!(
        price: parsed[:price],
        currency: parsed[:currency] || "BRL",
        scraped_at: Time.current
      )
    end

    # 5. Update analysis with current price data
    price_history = product.price_records.order(:scraped_at)
    prices = price_history.pluck(:price)

    analysis.update!(
      current_price: prices.last,
      avg_price: prices.any? ? (prices.sum / prices.size).round(2) : nil,
      lowest_price: prices.min,
      highest_price: prices.max
    )

    # 6. Enqueue the AI verdict job (Batch 3)
    AnalysisJob.perform_later(analysis.id) if defined?(AnalysisJob)

  rescue ScraperService::ScrapeError, ProductParserService::ParseError => e
    analysis.update!(status: "failed", explanation: "Scrape failed: #{e.message}")
    raise e
  end
end
