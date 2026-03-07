class ScraperService
  SCRAPER_API_URL = "https://api.scraperapi.com".freeze

  class ScrapeError < StandardError; end

  def initialize(url)
    @url = url
  end

  def call
    api_key = ENV.fetch("SCRAPER_API_KEY")
    uri = URI(SCRAPER_API_URL)
    uri.query = URI.encode_www_form(
      api_key: api_key,
      url: @url,
      render: "true"
    )

    response = Net::HTTP.get_response(uri)

    unless response.is_a?(Net::HTTPSuccess)
      raise ScrapeError, "ScraperAPI returned #{response.code}: #{response.message}"
    end

    response.body
  end
end
