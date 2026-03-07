class VerdictService
  class VerdictError < StandardError; end

  MODEL = "claude-sonnet-4-20250514"
  MAX_TOKENS = 500

  def initialize(analysis)
    @analysis = analysis
    @product = analysis.product
  end

  def call
    price_history = @product.price_records.order(:scraped_at)
    prices = price_history.pluck(:price, :scraped_at, :currency)

    prompt = build_prompt(prices)
    response = call_claude(prompt)
    parsed = parse_response(response)

    {
      verdict: parsed["verdict"],
      verdict_color: verdict_color(parsed["verdict"]),
      explanation: parsed["explanation"],
      confidence: parsed["confidence"]
    }
  end

  private

  def build_prompt(prices)
    current = prices.last
    price_values = prices.map(&:first)

    history_text = if prices.size > 1
      prices.map { |price, date, curr| "#{curr} #{price} on #{date.strftime('%Y-%m-%d')}" }.join("\n")
    else
      "Only one price point available: #{current[2]} #{current[0]} (today)"
    end

    <<~PROMPT
      You are Verdikt, a purchase advisor AI. Analyze this product and give a clear verdict.

      PRODUCT: #{@product.title}
      STORE: #{@product.store}
      CURRENT PRICE: #{current[2]} #{current[0]}

      PRICE HISTORY (last 90 days):
      #{history_text}

      STATS:
      - Average: #{current[2]} #{price_values.any? ? (price_values.sum / price_values.size).round(2) : 'N/A'}
      - Lowest: #{current[2]} #{price_values.min || 'N/A'}
      - Highest: #{current[2]} #{price_values.max || 'N/A'}
      - Data points: #{prices.size}

      INSTRUCTIONS:
      - Return EXACTLY one verdict: "great_deal", "fair", "overpaying", or "wait"
      - "great_deal": price is significantly below average or at/near historical low
      - "fair": price is within ~10% of the average, not remarkable but not inflated
      - "overpaying": price is significantly above average or recent history shows cheaper
      - "wait": there's a pattern suggesting a price drop is coming soon (seasonal sale, new model release, etc.)
      - Write the explanation in plain language, 2-3 sentences max
      - Be specific: mention actual prices, percentages, and timeframes
      - If only one data point exists, base verdict on general market knowledge of the product
      - Currency should match what the store uses

      Respond ONLY with valid JSON, no markdown, no code fences:
      {"verdict": "...", "explanation": "...", "confidence": "high|medium|low"}
    PROMPT
  end

  def call_claude(prompt)
    client = Anthropic::Client.new(api_key: ENV.fetch("ANTHROPIC_API_KEY"))

    response = client.messages.create(
      model: MODEL,
      max_tokens: MAX_TOKENS,
      messages: [{ role: "user", content: prompt }]
    )

    response.content.first.text
  rescue => e
    raise VerdictError, "Claude API error: #{e.message}"
  end

  def parse_response(response_text)
    # Strip any accidental markdown fences
    clean = response_text.strip.gsub(/\A```json\s*/, "").gsub(/\s*```\z/, "")
    parsed = JSON.parse(clean)

    unless %w[great_deal fair overpaying wait].include?(parsed["verdict"])
      raise VerdictError, "Invalid verdict: #{parsed['verdict']}"
    end

    parsed
  rescue JSON::ParserError => e
    raise VerdictError, "Failed to parse Claude response: #{e.message}"
  end

  def verdict_color(verdict)
    case verdict
    when "great_deal" then "green"
    when "fair" then "yellow"
    when "overpaying" then "red"
    when "wait" then "orange"
    end
  end
end
