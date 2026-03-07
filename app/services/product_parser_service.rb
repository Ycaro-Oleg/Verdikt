class ProductParserService
  class ParseError < StandardError; end

  def initialize(html, url)
    @doc = Nokogiri::HTML(html)
    @url = url
  end

  def call
    {
      title: extract_title,
      price: extract_price,
      currency: extract_currency,
      image_url: extract_image,
      store: extract_store
    }
  end

  private

  def extract_title
    # Priority: og:title > schema.org > h1 > title tag
    og_title = meta_content("og:title")
    return og_title if og_title.present?

    schema_title = json_ld_value("name")
    return schema_title if schema_title.present?

    h1 = @doc.at_css("h1")&.text&.strip
    return h1 if h1.present?

    @doc.at_css("title")&.text&.strip
  end

  def extract_price
    # Priority: schema.org/Product price > common meta tags > CSS patterns
    schema_price = json_ld_value("offers.price") || json_ld_value("offers.lowPrice")
    return parse_price(schema_price) if schema_price.present?

    meta_price = meta_content("product:price:amount") || meta_content("og:price:amount")
    return parse_price(meta_price) if meta_price.present?

    # Common CSS selectors for price
    price_selectors = [
      "[data-price]",
      ".price__current", ".price-current", ".product-price",
      ".a-price .a-offscreen",         # Amazon
      ".price--current .price__value", # Generic
      "#priceblock_ourprice",          # Amazon
      ".sales-price", ".offer-price",
      "[itemprop='price']"
    ]

    price_selectors.each do |selector|
      el = @doc.at_css(selector)
      next unless el

      # Try data-price attribute first
      data_price = el["data-price"] || el["content"]
      return parse_price(data_price) if data_price.present?

      text_price = el.text.strip
      parsed = parse_price(text_price)
      return parsed if parsed
    end

    # Last resort: regex scan for price patterns in the page
    price_pattern = /(?:R\$|US\$|\$|€|£)\s*[\d.,]+/
    matches = @doc.text.scan(price_pattern)
    if matches.any?
      return parse_price(matches.first)
    end

    nil
  end

  def extract_currency
    schema_currency = json_ld_value("offers.priceCurrency")
    return schema_currency if schema_currency.present?

    meta_currency = meta_content("product:price:currency") || meta_content("og:price:currency")
    return meta_currency if meta_currency.present?

    currency_el = @doc.at_css("[itemprop='priceCurrency']")
    return (currency_el["content"] || currency_el.text.strip) if currency_el

    # Infer from store domain or price format
    return "BRL" if @url.match?(/\.com\.br|mercadoli|shopee\.com\.br|americanas|magazineluiza/i)
    "USD"
  end

  def extract_image
    og_image = meta_content("og:image")
    return og_image if og_image.present?

    schema_image = json_ld_value("image")
    if schema_image.present?
      return schema_image.is_a?(Array) ? schema_image.first : schema_image
    end

    img = @doc.at_css("[itemprop='image']")
    return (img["src"] || img["content"]) if img

    # Common product image selectors
    img_selectors = [
      "#landingImage",          # Amazon
      ".product-image img",
      ".gallery img",
      ".main-image img"
    ]

    img_selectors.each do |selector|
      el = @doc.at_css(selector)
      return el["src"] if el&.[]("src").present?
    end

    nil
  end

  def extract_store
    URI.parse(@url).host&.sub(/\Awww\./, "")
  rescue URI::InvalidURIError
    nil
  end

  # --- Helpers ---

  def meta_content(name)
    node = @doc.at_css("meta[property='#{name}']") ||
           @doc.at_css("meta[name='#{name}']")
    value = node&.[]("content")&.strip
    value.presence
  end

  def json_ld_value(dotted_key)
    @json_ld_data ||= extract_json_ld
    keys = dotted_key.split(".")

    @json_ld_data.each do |data|
      value = keys.reduce(data) do |obj, key|
        break nil unless obj.is_a?(Hash)
        obj[key]
      end
      return value.to_s.strip if value.present?
    end

    nil
  end

  def extract_json_ld
    scripts = @doc.css("script[type='application/ld+json']")
    scripts.filter_map do |script|
      parsed = JSON.parse(script.text)
      if parsed.is_a?(Array)
        parsed.find { |item| item["@type"]&.match?(/Product/i) }
      elsif parsed["@type"]&.match?(/Product/i)
        parsed
      elsif parsed["@graph"]
        parsed["@graph"].find { |item| item["@type"]&.match?(/Product/i) }
      end
    rescue JSON::ParserError
      nil
    end.compact
  end

  def parse_price(value)
    return nil if value.blank?

    str = value.to_s.strip
    # Remove currency symbols and whitespace
    str = str.gsub(/[R$US€£\s]/, "")

    # Handle Brazilian format: 1.290,00 → 1290.00
    if str.match?(/\d{1,3}(\.\d{3})+(,\d{2})?$/)
      str = str.gsub(".", "").gsub(",", ".")
    # Handle format: 1,290.00
    elsif str.match?(/\d{1,3}(,\d{3})+(\.\d{2})?$/)
      str = str.gsub(",", "")
    # Handle simple comma decimal: 290,00
    elsif str.match?(/\d+(,)\d{2}$/)
      str = str.gsub(",", ".")
    end

    price = str.to_f
    price.positive? ? price : nil
  end
end
