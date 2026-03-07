# Verdikt — UI/UX Design Spec

## Design Direction

**Aesthetic:** Dark, precise, terminal-meets-financial-data. Think Bloomberg Terminal crossed with a modern fintech app. Not playful. Not corporate. Authoritative and fast.

**Feeling it should give:** "This tool knows what it's talking about."

**Reference file:** `verdikt_ui.html` is the full interactive prototype. Implement the Rails views to match it exactly.

---

## Typography

```
Display / Headings:  Syne (Google Fonts) — weights 700, 800
Body:                DM Sans — weights 300, 400, 500
Monospace / Labels:  DM Mono — weights 400, 500
```

Load via Google Fonts in `application.html.erb`.

---

## Color Palette

```css
--black:      #0a0a0a   /* page background */
--off-white:  #f2f0eb   /* primary text */
--card-bg:    #141414   /* cards */
--border:     #222222   /* all borders */
--text-muted: #666666   /* secondary text */

/* Verdict colors */
--green:      #00e676   /* GREAT DEAL */
--red:        #ff3b30   /* OVERPAYING */
--yellow:     #ffd600   /* FAIR PRICE */
--orange:     #ff9500   /* WAIT */

/* Verdict dim backgrounds */
--green-dim:  #002a14
--red-dim:    #2a0500
--yellow-dim: #2a2200
--orange-dim: #1e1200
```

---

## Layout Rules

- Max content width: `960px`, centered
- Page padding: `48px` horizontal on desktop, `20px` on mobile
- All borders: `1px solid var(--border)`
- Border radius: `16px` cards, `10px` inner elements, `6px` buttons, `100px` pills
- No drop shadows except: Pro plan card gets `box-shadow: 0 0 40px rgba(0,230,118,0.06)`

---

## Components

### Navigation
- Sticky, `backdrop-filter: blur(12px)`, `background: rgba(10,10,10,0.92)`
- Logo: `Syne 800` + green dot on the period
- Right: "How it works" · "Pricing" · "Sign in" · "Get started free" (filled button)

### Hero
- Eyebrow: `DM Mono 12px`, green, `letter-spacing: 2px`, uppercase
- H1: `Syne 800`, `clamp(52px, 7vw, 88px)`, `letter-spacing: -3px`, `line-height: 0.95`
- Second line of H1 is muted (`color: #333`) — creates depth
- Subheading: `DM Sans 300`, `18px`, muted, max `460px` wide
- Live analysis counter with blinking green dot

### URL Input Bar
- Full-width container, `border: 1px solid #333`, rounded `10px`
- Focus state: `border-color: var(--green)` + `box-shadow: 0 0 0 3px rgba(0,230,118,0.08)`
- Input: `DM Sans 300`, `15px`, transparent background
- Button: `Syne 700`, green background, black text, no border radius (fills right side)
- Hint text below in `DM Mono 11px`

### Ticker Strip
- Single line, `DM Mono 11px`, muted, CSS marquee animation `30s linear infinite`
- Shows recent verdicts scrolling — populated from last 20 analyses in DB

### Verdict Card
Structure (top to bottom):
1. Product image thumbnail (right) + store domain tag (DM Mono, muted) + product title (Syne 700)
2. **Verdict Badge** — the hero element. Color-matched background + text + border. `Syne 700 14px uppercase letter-spacing: 1px`
3. Explanation paragraph — `DM Sans 300`, `15px`, muted, `line-height: 1.65`
4. Price Stats Grid — 4 columns: Now / Average / Lowest / Highest. `DM Mono` labels, `Syne 800` values. "Now" is colored per verdict.
5. Alert strip (Pro feature teaser) — subtle green-tinted banner
6. Action buttons row: "Share verdict" · "Track this" · "View product →" (primary, green)

### Verdict Badge States
| Verdict | Badge Color | Background | Border |
|---|---|---|---|
| GREAT DEAL | `#00e676` | `#002a14` | `rgba(0,230,118,0.2)` |
| OVERPAYING | `#ff3b30` | `#2a0500` | `rgba(255,59,48,0.2)` |
| FAIR PRICE | `#ffd600` | `#2a2200` | `rgba(255,214,0,0.2)` |
| WAIT | `#ff9500` | `#1e1200` | `rgba(255,149,0,0.2)` |

### "Same Thing Cheaper" Card
- Appears below the verdict card when AI finds a cheaper equivalent
- Purple accent (`#cc88ff`) to visually distinguish from verdict
- Shows: product thumb, name, store + rating, price in green, savings delta
- Only renders if `analysis.cheaper_alternative` is present

### Loading / Analyzing State
- Verdict card placeholder with 3 animated green dots (staggered `pulse` animation)
- `DM Mono` text: "Analyzing product..." then "Generating verdict..."
- Powered by Turbo Streams — card updates in place when job completes

### Features Grid
- `3 × 2` grid
- `1px` gaps between cells (use `gap: 1px; background: var(--border)` on container)
- Each cell: `background: var(--card-bg)`, `32px` padding
- Icon: `28px` emoji, `margin-bottom: 16px`
- Title: `Syne 700 17px`
- Description: `DM Sans 300 14px` muted

### Pricing Cards
- Side by side, `max-width: 640px`
- Free: standard border
- Pro: `border-color: var(--green)` + subtle green glow
- Plan name in `DM Mono`, all caps, muted (green for Pro)
- Price: `Syne 800 40px letter-spacing: -2px`
- Feature list: each item separated by `border-bottom: 1px solid #1a1a1a`
- Checkmarks in green, dashes for unavailable in `#333`

---

## Page Routes → View Mapping

| Route | View | Notes |
|---|---|---|
| `GET /` | `home/index` | Hero + URL input + ticker + features + pricing |
| `POST /analyses` | redirect → analysis path | Enqueue job, redirect with Turbo |
| `GET /analyses/:id` | `analyses/show` | Verdict card, polling until complete |
| `GET /dashboard` | `dashboard/index` | Grid of past analyses (auth required) |
| `GET /pricing` | `pricing/index` | Full pricing page |

---

## Turbo / Async Pattern

1. `POST /analyses` → enqueue `AnalysisJob`, return `analysis` with status `pending`
2. Redirect to `GET /analyses/:id`
3. Page renders loading state immediately
4. Turbo Stream polls `GET /analyses/:id` every 2 seconds
5. When `analysis.status == 'complete'`, stream replaces `#verdict-card` with rendered card
6. Animate in: `opacity 0 → 1`, `translateY(8px → 0)`, `transition: 0.3s`

---

## Mobile (≤768px)

- Nav: hide links, keep logo + "Get started" button
- Hero: `padding: 60px 20px 40px`, H1 drops to `clamp(40px, 12vw, 60px)`
- URL input: button text becomes "→", font smaller
- Price stats grid: `2 × 2` instead of `4 × 1`
- Features grid: `1` column
- Pricing grid: `1` column, Pro card first

---

## Tailwind Note

This project uses Tailwind. However, the color palette, typography, and component styles are **custom CSS** defined in `app/assets/stylesheets/application.css`. Use Tailwind only for spacing utilities (`p-`, `m-`, `gap-`, `flex`, `grid`). Do not rely on Tailwind for colors or typography — use CSS variables.

---

## Do Not

- No white or light backgrounds anywhere
- No purple gradients (generic AI look)
- No Inter or Roboto fonts
- No card drop shadows (except Pro plan)
- No rounded corners above `16px`
- No emoji in button labels
- No animations longer than `0.4s`
