# Verdikt — Build Plan for Claude Code CLI

## What We're Building

A purchase advisor web app. Users paste any product URL → the app scrapes the product, analyzes the price, and returns a plain-language verdict: **BUY / WAIT / OVERPAYING / GREAT DEAL**.

Not a price tracker. A decision engine.

---

## Stack

| Layer | Technology |
|---|---|
| Backend | Ruby on Rails 8 (API + Hotwire/Turbo) |
| Database | PostgreSQL |
| Background Jobs | Sidekiq + Redis |
| Scraping | ScraperAPI (external service) + Nokogiri |
| AI Verdict | Anthropic Claude API |
| Frontend | Hotwire/Turbo + Tailwind CSS |
| Payments | Stripe |
| Hosting | Railway.app |
| Domain/CDN | Cloudflare |
| Email | Resend.com |

---

## Environment Variables (required before any batch)

```
DATABASE_URL
REDIS_URL
SCRAPER_API_KEY        # scraperapi.com
ANTHROPIC_API_KEY      # claude api
STRIPE_SECRET_KEY
STRIPE_WEBHOOK_SECRET
RESEND_API_KEY
```

---

## Data Models

### User
- email, password (Devise)
- plan: `free | pro`
- checks_used_this_month (integer)
- stripe_customer_id

### Product
- url (original URL pasted)
- title
- store (extracted domain)
- image_url
- last_scraped_at

### PriceRecord
- product_id
- price (decimal)
- currency
- scraped_at

### Analysis
- product_id
- user_id
- verdict: `great_deal | fair | overpaying | wait`
- verdict_color: `green | yellow | red | orange`
- explanation (text — AI-generated)
- current_price
- avg_price
- lowest_price
- highest_price
- created_at

### Alert
- user_id
- product_id
- target_price
- triggered_at
- active (boolean)

---

## Build Batches

Work through these in order. Each batch is independently deployable.

---

### Batch 1 — Rails Foundation

- New Rails 8 app in API + Hotwire mode
- PostgreSQL configured
- Devise for auth (register, login, logout)
- Redis + Sidekiq configured and mounted at `/sidekiq` (protected)
- All environment variables loaded via Rails credentials or dotenv
- Railway.app deployment configured (Procfile: web + worker)
- Health check endpoint: `GET /health` → `{ status: "ok" }`
- **Goal:** App boots on Railway, users can register/login

---

### Batch 2 — Scraping Pipeline

- `ScraperService` — takes a URL, calls ScraperAPI, returns raw HTML
  - Use ScraperAPI with `render=true` for JS-heavy pages
  - Endpoint: `http://api.scraperapi.com?api_key=KEY&url=URL&render=true`
- `ProductParserService` — takes HTML + URL, uses Nokogiri to extract:
  - Title (og:title, h1, or product schema)
  - Price (schema.org/Product, common CSS patterns, meta tags)
  - Currency
  - Image URL
- `ProductScrapeJob` (Sidekiq) — async job that:
  1. Calls ScraperService
  2. Calls ProductParserService
  3. Creates/updates Product record
  4. Creates PriceRecord with current price + timestamp
- Handle scrape failures gracefully (mark product as `scrape_failed`, notify user)
- **Goal:** Paste a URL → product + price saved to DB

---

### Batch 3 — AI Verdict Engine

- `VerdictService` — takes a Product with its PriceRecord history, calls Claude API
- Prompt includes: product title, current price, price history (last 90 days), currency, store
- Claude returns structured JSON:
  ```json
  {
    "verdict": "overpaying",
    "verdict_color": "red",
    "explanation": "This product was R$40 cheaper 3 weeks ago. The current price is 23% above its 90-day average. We recommend waiting.",
    "confidence": "high"
  }
  ```
- `AnalysisJob` (Sidekiq) — runs after scrape completes, saves Analysis record
- Use `claude-sonnet-4-20250514`, max_tokens: 500
- **Goal:** Scraped product gets an AI verdict stored in DB

---

### Batch 4 — Core UI

Single-page flow. No SPA. Hotwire handles async updates.

**Pages:**
- `/` — Landing page with URL input box
- `/analyses/:id` — Verdict card page
- `/dashboard` — User's past analyses (logged-in only)

**Verdict card displays:**
- Product title + image
- Verdict badge (color-coded: 🟢🟡🔴⏳)
- Plain-language explanation paragraph
- Price stats: current / average / lowest / highest
- "Check another product" CTA
- Share button (copies link to clipboard)

**Flow:**
1. User pastes URL → `POST /analyses` → job enqueued → page shows "Analyzing..."
2. Turbo streams update the page when analysis is complete (poll or ActionCable)
3. Verdict card appears

- **Goal:** Full working product loop in browser

---

### Batch 5 — Monetization

- Free plan: 5 analyses/month (tracked via `checks_used_this_month`, reset monthly via scheduled job)
- Pro plan: $9/month — unlimited analyses + email alerts
- Credit packs: 20 checks for $4.99 (one-time, tracked as `bonus_credits`)
- Stripe Checkout for subscriptions + one-time payments
- Stripe webhook handler: `POST /webhooks/stripe`
  - Handle: `checkout.session.completed`, `customer.subscription.deleted`, `invoice.payment_failed`
- Paywall: intercept analysis request if user is over limit → redirect to upgrade page
- `/pricing` page with plan comparison

- **Goal:** Stripe payments working end to end

---

### Batch 6 — Price Drop Alerts

- Users can set a target price alert on any product they've analyzed
- `AlertCheckJob` — runs every 6 hours via Sidekiq-cron, re-scrapes tracked products, checks if current price ≤ target
- On trigger: send email via Resend, mark alert as triggered
- Email template: product name, old price, new price, link to fresh analysis
- Pro users only

- **Goal:** Automated price drop email alerts

---

### Batch 7 — Brazilian Market

- Support Mercado Livre API directly (free, no scraping needed for ML products)
  - `MercadoLivreService` — extract item ID from URL, call ML Items API
- Support Americanas, Magazine Luiza, Shopee BR via ScraperAPI
- Portuguese UI: i18n with `pt-BR` locale, auto-detect based on store domain
- Display prices in BRL with proper formatting (R$ 1.290,00)
- SEO pages targeting Brazilian queries (static, pre-rendered)

- **Goal:** Brazilian stores work natively, UI in Portuguese

---

### Batch 8 — Shareable Verdict Card

- `GET /analyses/:id/card.png` — generates a shareable verdict card image
- Use `Grover` gem (headless Chrome) or `imgkit` to render an HTML template to PNG
- Card shows: product title, verdict badge, one-line explanation, verdikt.app URL
- "Share" button on verdict page copies the card URL to clipboard
- Open Graph meta tags on `/analyses/:id` so shared links preview the card

- **Goal:** Viral sharing mechanic — verdict card spreads on WhatsApp/Reddit

---

## Infrastructure (Production)

### Railway.app Setup
- Two services: `web` (Rails Puma) and `worker` (Sidekiq)
- One PostgreSQL plugin
- One Redis plugin
- Deploy via GitHub push (connect repo to Railway)
- Set all env vars in Railway dashboard
- `Procfile`:
  ```
  web: bundle exec puma -C config/puma.rb
  worker: bundle exec sidekiq -C config/sidekiq.yml
  ```

### Cloudflare
- Point domain to Railway-provided URL
- Enable proxying for DDoS protection
- SSL handled automatically

### Monitoring
- Sidekiq web UI at `/sidekiq` (BasicAuth protected)
- Rails log to STDOUT (Railway captures automatically)
- Add Sentry (free tier) for error tracking — `gem 'sentry-rails'`

### Estimated Monthly Cost at Launch
| Service | Cost |
|---|---|
| Railway (web + worker + DB + Redis) | $5–$10 |
| ScraperAPI (free tier: 1k/month) | $0 |
| Anthropic API (est. 1k analyses) | ~$3 |
| Resend (free tier) | $0 |
| **Total** | **~$10–$15** |

At 500 paying users (~$4,500 MRR):
| Service | Cost |
|---|---|
| Railway | $20 |
| ScraperAPI (100k/month) | $49 |
| Anthropic API | ~$30 |
| **Total** | **~$100** |

---

## Security Checklist (before launch)

- [ ] Rate limit URL submissions per IP (Rack::Attack)
- [ ] Sanitize all scraped content before storing
- [ ] CSRF protection enabled (Rails default)
- [ ] Stripe webhook signature verified
- [ ] Sidekiq UI behind BasicAuth
- [ ] No API keys in source code — all in env vars
- [ ] Content Security Policy headers

---

## Launch Sequence

1. Batches 1–4 complete → soft launch, free, collect feedback
2. Batch 5 → monetization live
3. Batches 6–7 → Brazilian market push
4. Batch 8 → viral sharing → Reddit/WhatsApp distribution push

---

## Notes for Claude Code

- Build one batch at a time. Do not proceed to the next batch until the current one is working.
- Write tests for Services (VerdictService, ProductParserService) — these are the core logic.
- Scraping is async — never block the web request waiting for a scrape.
- Keep the UI minimal. One job: show the verdict clearly.
- The AI prompt in VerdictService is critical — iterate on it to get clean, confident verdicts.
