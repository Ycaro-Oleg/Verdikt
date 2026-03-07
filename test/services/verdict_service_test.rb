require "test_helper"

class VerdictServiceTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "test@example.com", password: "password123")
    @product = Product.create!(url: "https://amazon.com.br/dp/B123", title: "Sony WH-1000XM5", store: "amazon.com.br")
    @product.price_records.create!(price: 1890.0, currency: "BRL", scraped_at: 30.days.ago)
    @product.price_records.create!(price: 1650.0, currency: "BRL", scraped_at: 15.days.ago)
    @product.price_records.create!(price: 1390.0, currency: "BRL", scraped_at: Time.current)
    @analysis = Analysis.create!(product: @product, user: @user, status: "analyzing",
      current_price: 1390.0, avg_price: 1643.33, lowest_price: 1390.0, highest_price: 1890.0)
  end

  test "parses valid great_deal response" do
    service = VerdictService.new(@analysis)
    json = '{"verdict": "great_deal", "explanation": "This is the lowest price in 30 days.", "confidence": "high"}'

    result = service.send(:parse_response, json)
    assert_equal "great_deal", result["verdict"]
    assert_equal "high", result["confidence"]
  end

  test "parses response with markdown fences" do
    service = VerdictService.new(@analysis)
    json = "```json\n{\"verdict\": \"fair\", \"explanation\": \"Price is average.\", \"confidence\": \"medium\"}\n```"

    result = service.send(:parse_response, json)
    assert_equal "fair", result["verdict"]
  end

  test "raises on invalid verdict" do
    service = VerdictService.new(@analysis)
    json = '{"verdict": "maybe_buy", "explanation": "Not sure.", "confidence": "low"}'

    assert_raises(VerdictService::VerdictError) do
      service.send(:parse_response, json)
    end
  end

  test "raises on invalid JSON" do
    service = VerdictService.new(@analysis)

    assert_raises(VerdictService::VerdictError) do
      service.send(:parse_response, "not valid json at all")
    end
  end

  test "maps verdict to correct color" do
    service = VerdictService.new(@analysis)

    assert_equal "green", service.send(:verdict_color, "great_deal")
    assert_equal "yellow", service.send(:verdict_color, "fair")
    assert_equal "red", service.send(:verdict_color, "overpaying")
    assert_equal "orange", service.send(:verdict_color, "wait")
  end
end
