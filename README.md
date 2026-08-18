<p align="center">
  <img src="https://img.shields.io/badge/python-3.10+-3776AB?style=for-the-badge&logo=python&logoColor=white" />
  <img src="https://img.shields.io/badge/Playwright-2bd27e?style=for-the-badge&logo=playwright&logoColor=white" />
  <img src="https://img.shields.io/badge/Discord-Webhooks-5865F2?style=for-the-badge&logo=discord&logoColor=white" />
  <img src="https://img.shields.io/badge/license-MIT-yellow?style=for-the-badge" />
</p>

<h1 align="center">Job Scraper Bot</h1>

<p align="center">
  <b>Automated daily job scraper that hunts Web3 / Crypto & Cruise / Maritime IT positions, ranks them by relevance, and delivers a prioritised report straight to Discord.</b>
</p>

<p align="center">
  <a href="#-quick-start">Quick Start</a> &bull;
  <a href="#-how-it-works">How It Works</a> &bull;
  <a href="#-scraped-sources">Sources</a> &bull;
  <a href="#%EF%B8%8F-configuration">Configuration</a> &bull;
  <a href="#-deployment">Deployment</a>
</p>

---

## Highlights

| Feature | Details |
|---|---|
| **15+ job sources** | Web3.career, CryptoJobsList, CryptocurrencyJobs, CryptoJobs, FindCryptoJobs, Bondex, RemoteOK, Wellfound, Delphi Ventures, Telegram channels, Carnival Ship Jobs, AllCruiseJobs, Selection Partners, PeopleConquest, Douro Azul |
| **Smart ranking** | Three-tier priority system ("Nuno Filter") — Perfect, Good, and Weak matches — plus automatic blacklisting of irrelevant roles |
| **Concurrent scraping** | All sources are scraped in parallel via `asyncio.gather` for maximum speed |
| **Deduplication** | URL + title normalisation prevents the same job from appearing twice across runs |
| **Discord reports** | Colour-coded embeds split into **Crypto / Web3** and **Cruise / Maritime IT** sections |
| **Web dashboard** | React UI + FastAPI: calendar, LLM job agents, **resolved models + connectivity test**, resume → ranker overrides, **system status**, **hard refresh**, **Discord on/off** (without stopping scrapes) |
| **Retry logic** | Retries with backoff for transient HTTP failures and empty payloads |
| **Graceful shutdown** | Handles `SIGTERM` / `SIGINT` cleanly — safe for systemd and Docker |

## Assessment-safe live ingestion path

This repository keeps its original architecture intact, but the assessment demo uses a single legitimate public source: Jobicy.

- Source boundary: `JobSource` -> `PublicApiJobSource` -> `JobicySource`
- Data source: `https://jobicy.com/api/v2/remote-jobs`
- Safety model: public API only; no browser automation for the live path; no auth bypass; no CAPTCHA bypass; no stealth techniques
- Ingestion behavior: public JSON fetch, retry/backoff handling, empty-list validation, dedupe against seen jobs, health status persisted in JSON
- Dashboard status: `/api/ingestion/health` and `/api/ingestion/run` expose the live source state

This keeps the demo reproducible while preserving the existing project structure and providing a clean migration boundary for compliant public sources.

---

## How It Works

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│   Scrape     │────▶│    Rank      │────▶│  Deduplicate │────▶│   Notify     │
│  15+ sources │     │  (Nuno       │     │  (URL +      │     │  (Discord    │
│  concurrently│     │   Filter)    │     │   title)     │     │   webhook)   │
└──────────────┘     └──────────────┘     └──────────────┘     └──────────────┘
```

1. **Scrape** — Playwright renders JS-heavy pages; BeautifulSoup parses the HTML. All scrapers run concurrently.
2. **Rank** — Each job is classified against your profile:
   - **Perfect Match** — DevOps, SysAdmin, SRE, Infrastructure, Node Operator + Linux/Python/Docker keywords
   - **Good Match** — IT Support, Datacenter Tech, Solutions Architect + hardware/network keywords
   - **Weak Match** — Generic technical roles with some relevance
   - **Blacklisted** — Marketing, Sales, HR, Legal, Finance — filtered out automatically
3. **Deduplicate** — Seen jobs are tracked in `seen_jobs.json` so you never get the same listing twice.
4. **Notify** — A colour-coded Discord report lands in your channel every morning.

---

## Scraped Sources

### Crypto / Web3

| Source | URL |
|---|---|
| Web3.career | `web3.career` |
| CryptoJobsList | `cryptojobslist.com` |
| CryptocurrencyJobs | `cryptocurrencyjobs.co` |
| CryptoJobs | `cryptojobs.com` |
| FindCryptoJobs | `findcryptojobs.xyz` |
| Bondex Network | `network.bondex.app` |
| RemoteOK | `remoteok.com` |
| Wellfound | `wellfound.com` |
| Delphi Ventures | `jobs.delphiventures.io` |
| Telegram | Multiple channels |

### Cruise / Maritime IT

| Source | URL |
|---|---|
| Carnival Ship Jobs | `shipjobs.carnival.com` |
| AllCruiseJobs | `allcruisejobs.com` |
| Selection Partners | `selectionpartners.net` |
| PeopleConquest | `peopleconquest.com` |
| Douro Azul | `douroazul.com` |

---

## Quick Start

### Prerequisites

- **Python 3.10+**
- **Docker Desktop / Docker Engine** for the container path
- optional: **Discord webhook URL** for the legacy notification flow

### Install

```bash
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### Configure

```bash
cp .env.example .env
# edit .env with your local environment variables
```

### Run the assessment ingestion path

```bash
# direct Python check (real Jobicy API; no browser automation)
python -c "from main import JobicySource; s=JobicySource(); jobs=s.fetch_jobs(); print(len(jobs), s.status, s.get_health_snapshot())"

# API-driven ingestion
uvicorn api.app:app --reload --host 127.0.0.1 --port 8765
# then call:
# GET http://127.0.0.1:8765/api/ingestion/health
# POST http://127.0.0.1:8765/api/ingestion/run
```

### Run the frontend

```bash
cd web && npm install && npm run dev
```

### Run Docker

```bash
docker compose build
docker compose up
```

The API is served on port `8765` and the dashboard is expected on the Vite dev port or behind the same container port when deployed.

---

## Configuration

All configuration is done via **environment variables** (or a `.env` file).

| Variable | Default | Description |
|---|---|---|
| `DISCORD_WEBHOOK_URL` | *(none)* | Discord webhook for notifications |
| `SCRAPE_SCHEDULE_TIME` | `09:00` | Daily scrape time (HH:MM, 24h format) |
| `JOB_SCRAPER_STATE_DIR` | *(none)* | Optional state directory for persisted dedupe / health files |
| `JOBICY_SIMULATE_FAILURE` | `none` | Demo-only failure mode: `none`, `timeout`, `429`, `empty`, or `500` |
| `DASHBOARD_ACCESS_CODE` | *(none)* | Optional dashboard access code |
| `DASHBOARD_JWT_SECRET` | derived from access code | JWT secret for dashboard auth |

### Health and ingestion endpoints

```http
GET /api/health
GET /api/ingestion/health
POST /api/ingestion/run
POST /api/ingestion/simulate
```

The ingestion response includes:

- `source_name`
- `status`
- `last_attempt`
- `last_successful_sync`
- `jobs_fetched`
- `jobs_new`
- `jobs_duplicates`
- `jobs_failed`
- `retry_count`
- `last_error`

### Failure simulation

```bash
curl -X POST http://127.0.0.1:8765/api/ingestion/simulate -H 'Content-Type: application/json' -d '{"mode":"timeout"}'
```

Valid modes:

- `none`
- `timeout`
- `429`
- `empty`
- `500`

### Customising the Ranking

Edit the `JobRanker` class in `main.py` to adjust:

- `PERFECT_TITLES` / `PERFECT_KEYWORDS` — your ideal roles
- `GOOD_TITLES` / `GOOD_KEYWORDS` — secondary matches
- `BLACKLIST_TITLES` / `BLACKLIST_KEYWORDS` — roles to filter out

---

## Deployment

### systemd (Ubuntu / Debian)

See [systemd_setup.md](systemd_setup.md) for a step-by-step guide to run the bot 24/7 on a Linux server.

### Docker

This project includes a containerized API + scheduler path via Docker Compose:

```bash
docker compose build
docker compose up -d
```

Then verify the health endpoint:

```bash
curl http://127.0.0.1:8765/api/health
```

### Important note

The assessment demo does not invent or hardcode jobs. The live Jobicy path is verified against the public API and the app exposes source health and metrics only from that live flow.

---

## Project Structure

```
JobScraper/
├── main.py                  # Scrapers, ranker, notifier, scheduler
├── app_settings.py          # Dashboard-persisted Discord on/off (under data/)
├── api/                     # FastAPI dashboard backend
├── web/                     # Vite + React dashboard frontend
├── test_cruise_scrapers.py  # Quick test for cruise/maritime scrapers
├── requirements.txt         # Python dependencies
├── .env.example             # Example environment file
├── .gitignore               # Git ignore rules
├── systemd_setup.md         # Linux deployment guide
└── README.md                # You are here
```

### Runtime files (git-ignored)

| File | Purpose |
|---|---|
| `seen_jobs.json` | Deduplication memory (URLs + titles) |
| `data/app_settings.json` | Dashboard toggle for Discord notifications (created when you use the UI) |
| `data/ranker_overrides.json` | LLM-added JobRanker phrases from resume review |
| `job_scraper.log` | Application log |
| `job_scraper.lock` | Prevents duplicate instances |
| `debug_*.png` | Screenshots saved when a scraper finds 0 jobs |

---

## CLI Reference

```
usage: main.py [-h] [--once]

Job Scraper Bot

options:
  -h, --help  show this help message and exit
  --once      Run scrapers once then exit (no scheduler)
```

---

## Troubleshooting

| Problem | Solution |
|---|---|
| **No jobs found** | Check `job_scraper.log` — the site's HTML may have changed. Update selectors in the relevant scraper class. |
| **Discord not receiving messages** | Verify `DISCORD_WEBHOOK_URL` is set. In the dashboard, ensure **Discord messages** is on and **System status → API** is green. Test the webhook with: `curl -X POST "$DISCORD_WEBHOOK_URL" -H "Content-Type: application/json" -d '{"content":"test"}'` |
| **Playwright errors** | Run `playwright install chromium` to ensure the browser is installed. |
| **Duplicate instance** | Delete `job_scraper.lock` if a previous run crashed without releasing it. |

---

## Contributing

Issues and pull requests are welcome! If a scraper stops working because a site changed its HTML, please open an issue with the site name and the error from the log.

---

## License

This project is open source and available for personal use.

---

<p align="center"><i>Built to bridge the gap from SysAdmin to Web3.</i></p>
