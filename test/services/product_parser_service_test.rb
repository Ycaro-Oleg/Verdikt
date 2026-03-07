require "test_helper"

class ProductParserServiceTest < ActiveSupport::TestCase
  test "parses product from og tags" do
    html = <<~HTML
      <html>
      <head>
        <meta property="og:title" content="Sony WH-1000XM5">
        <meta property="og:image" content="https://example.com/img.jpg">
        <meta property="product:price:amount" content="1390.00">
        <meta property="product:price:currency" content="BRL">
      </head>
      <body></body>
      </html>
    HTML

    result = ProductParserService.new(html, "https://www.amazon.com.br/dp/B123").call

    assert_equal "Sony WH-1000XM5", result[:title]
    assert_equal 1390.0, result[:price]
    assert_equal "BRL", result[:currency]
    assert_equal "https://example.com/img.jpg", result[:image_url]
    assert_equal "amazon.com.br", result[:store]
  end

  test "parses product from JSON-LD schema" do
    html = <<~HTML
      <html>
      <head>
        <script type="application/ld+json">
        {
          "@type": "Product",
          "name": "MacBook Air M3",
          "image": "https://example.com/mac.jpg",
          "offers": {
            "price": "8499.00",
            "priceCurrency": "BRL"
          }
        }
        </script>
      </head>
      <body></body>
      </html>
    HTML

    result = ProductParserService.new(html, "https://www.magazineluiza.com.br/product/123").call

    assert_equal "MacBook Air M3", result[:title]
    assert_equal 8499.0, result[:price]
    assert_equal "BRL", result[:currency]
  end

  test "parses Brazilian price format" do
    html = <<~HTML
      <html>
      <head><title>Test Product</title></head>
      <body>
        <span class="price-current">R$ 1.290,00</span>
      </body>
      </html>
    HTML

    result = ProductParserService.new(html, "https://www.americanas.com.br/product/123").call

    assert_equal 1290.0, result[:price]
    assert_equal "BRL", result[:currency]
  end

  test "extracts store domain without www" do
    html = "<html><body></body></html>"
    result = ProductParserService.new(html, "https://www.shopee.com.br/item/123").call

    assert_equal "shopee.com.br", result[:store]
  end
end
