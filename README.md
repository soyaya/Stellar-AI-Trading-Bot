# Stellar AI Trading Bot

An AI-assisted, rule-based trading system built on the [Stellar](https://stellar.org) network.  
It combines deterministic strategy logic with machine-learning signal scoring, strict risk management, and a real-time dashboard.

---

## Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Folder Structure](#folder-structure)
4. [File Reference](#file-reference)
5. [Data Flow](#data-flow)
6. [Development Phases](#development-phases)
7. [Quick Start](#quick-start)
8. [Environment Variables](#environment-variables)
9. [Running Tests](#running-tests)
10. [Contributing](#contributing)
11. [Roadmap](#roadmap)

---

## Overview

| Property | Value |
|---|---|
| Network | Stellar (testnet + mainnet) |
| Language | Python 3.11 (bot + API), TypeScript (frontend), Rust (contracts) |
| Database | PostgreSQL 16 |
| Cache / Queue | Redis 7 |
| API | FastAPI + WebSocket |
| Frontend | React + TypeScript + Vite + Tailwind |
| Contracts | Soroban (Stellar smart contracts) |
| CI/CD | GitHub Actions |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        Stellar Network                       │
│              Horizon API  ·  DEX  ·  Soroban                │
└────────────────────────┬────────────────────────────────────┘
                         │ market data / order submission
                         ▼
┌──────────────────────────────────────────────────────────────┐
│                        Bot Process                           │
│                                                              │
│  ┌─────────────┐   ┌──────────────┐   ┌──────────────────┐  │
│  │ Data Engine │──▶│Strategy Engine│──▶│   AI Engine      │  │
│  │             │   │              │   │  (signal scorer) │  │
│  │ • ingest    │   │ • EMA        │   │  • features      │  │
│  │ • normalize │   │ • RSI        │   │  • XGBoost model │  │
│  │ • store     │   │ • MACD       │   │  • confidence    │  │
│  └─────────────┘   │ • Bollinger  │   └────────┬─────────┘  │
│         │          │ • Volume     │            │             │
│         ▼          └──────────────┘            ▼             │
│  ┌─────────────┐                    ┌──────────────────────┐ │
│  │  PostgreSQL │                    │   Risk Management    │ │
│  │  (candles,  │                    │  • position sizing   │ │
│  │   signals,  │                    │  • stop-loss / TP    │ │
│  │   trades)   │                    │  • drawdown breaker  │ │
│  └─────────────┘                    └──────────┬───────────┘ │
│                                                │             │
│                                                ▼             │
│                                    ┌──────────────────────┐  │
│                                    │  Execution Engine    │  │
│                                    │  paper | live        │  │
│                                    └──────────────────────┘  │
└──────────────────────────────────────────────────────────────┘
                         │ REST + WebSocket
                         ▼
┌──────────────────────────────────────────────────────────────┐
│                       API Layer (FastAPI)                     │
│  /signals  /trades  /performance  /backtest  ws://stream     │
└────────────────────────┬─────────────────────────────────────┘
                         │
                         ▼
┌──────────────────────────────────────────────────────────────┐
│                   Frontend Dashboard (React)                  │
│  Signal feed · Trade history · Equity curve · Backtest UI    │
└──────────────────────────────────────────────────────────────┘
```

---

## Folder Structure

```
Stellar-AI-Trading-Bot/
│
├── bot/                          # Core trading bot (Python)
│   ├── main.py                   # Entry point — starts all engines
│   ├── config.py                 # Loads & validates env vars
│   ├── logger.py                 # Structured JSON logger
│   │
│   ├── data_engine/              # Data ingestion & storage
│   │   ├── horizon_client.py     # Stellar Horizon API wrapper
│   │   ├── ingestion.py          # Candle / trade ingestion services
│   │   ├── normalization.py      # Price & volume normalization
│   │   ├── models.py             # SQLAlchemy ORM models
│   │   └── backfill.py           # Historical data backfill script
│   │
│   ├── strategy_engine/          # Signal generation
│   │   ├── base.py               # Abstract Strategy interface
│   │   ├── registry.py           # Strategy registry & loader
│   │   ├── signal.py             # Signal dataclass
│   │   └── strategies/
│   │       ├── ema_crossover.py  # EMA fast/slow crossover
│   │       ├── rsi.py            # RSI mean-reversion
│   │       ├── bollinger.py      # Bollinger Band breakout
│   │       ├── macd.py           # MACD crossover
│   │       └── volume_breakout.py# Volume-spike breakout
│   │
│   ├── ai_engine/                # ML signal scoring
│   │   ├── features.py           # Feature engineering pipeline
│   │   ├── trainer.py            # Model training & evaluation
│   │   ├── predictor.py          # score_signal() inference service
│   │   ├── monitor.py            # Prediction drift monitoring
│   │   ├── retrain.py            # Automated retraining job
│   │   └── models/               # Saved model artifacts (.pkl)
│   │
│   ├── execution_engine/         # Order management
│   │   ├── order.py              # Order & Trade dataclasses
│   │   ├── paper_trader.py       # Paper trading (virtual portfolio)
│   │   ├── live_trader.py        # Live Stellar DEX execution
│   │   └── state_machine.py      # Order lifecycle state machine
│   │
│   ├── risk_management/          # Risk controls
│   │   ├── position_sizer.py     # Fixed-fractional & Kelly sizing
│   │   ├── stop_loss.py          # Stop-loss & take-profit logic
│   │   ├── circuit_breaker.py    # Drawdown & daily-loss halts
│   │   └── alerts.py             # Slack / email risk alerts
│   │
│   └── backtesting/              # Historical simulation
│       ├── engine.py             # Event-driven backtest loop
│       ├── replay.py             # Candle replay iterator
│       ├── metrics.py            # Sharpe, drawdown, win-rate, etc.
│       ├── report.py             # HTML / PDF report generator
│       └── cli.py                # CLI entry point for backtests
│
├── api/                          # FastAPI application
│   ├── main.py                   # App factory, CORS, startup
│   ├── auth.py                   # JWT issue & validation
│   ├── dependencies.py           # Shared FastAPI dependencies
│   ├── routers/
│   │   ├── signals.py            # GET /signals
│   │   ├── trades.py             # GET /trades
│   │   ├── performance.py        # GET /performance
│   │   ├── backtest.py           # POST /backtest, GET /backtest/{id}
│   │   └── ws.py                 # WebSocket signal & trade streams
│   └── middleware/
│       └── rate_limit.py         # Per-IP / per-token rate limiting
│
├── frontend/                     # React + TypeScript dashboard
│   ├── src/
│   │   ├── components/           # Reusable UI components
│   │   ├── pages/                # Route-level page components
│   │   └── hooks/                # Custom React hooks (WebSocket, etc.)
│   └── ...                       # Vite config, package.json, etc.
│
├── contracts/                    # Soroban smart contracts (Rust)
│   ├── src/
│   │   ├── trade_executor.rs     # On-chain DEX swap contract
│   │   └── stop_loss.rs          # On-chain stop-loss enforcement
│   └── tests/
│       └── test_trade_executor.rs
│
├── devops/                       # Infrastructure & observability
│   ├── docker/                   # Per-service Dockerfiles
│   ├── k8s/                      # Kubernetes manifests
│   ├── grafana/                  # Dashboard JSON exports
│   └── prometheus/               # Scrape configs & alert rules
│
├── tests/                        # Test suite
│   ├── unit/                     # Fast, isolated unit tests
│   ├── integration/              # DB + API integration tests
│   └── fixtures/                 # Shared test data & factories
│
├── scripts/                      # One-off operational scripts
│   ├── backfill.py               # Backfill historical candles
│   ├── retrain_model.py          # Trigger model retraining
│   └── seed_db.py                # Seed DB with test data
│
├── docs/                         # Extended documentation
│
├── .github/
│   ├── workflows/
│   │   └── ci.yml                # Lint → test → build pipeline
│   └── ISSUE_TEMPLATE/
│       ├── bug_report.md
│       └── feature_request.md
│
├── docker-compose.yml            # Local dev stack
├── pyproject.toml                # Python deps & build config
├── Makefile                      # Developer shortcuts
├── .env.example                  # Required environment variables
├── .pre-commit-config.yaml       # black, isort, flake8 hooks
├── .gitignore
└── README.md
```

---

## File Reference

### `bot/config.py`
Loads all environment variables via `pydantic-settings`. Raises a clear error at startup if any required variable is missing. Single source of truth for all configuration values.

### `bot/logger.py`
Configures `structlog` for structured JSON output. Log level controlled by `LOG_LEVEL` env var. All modules import the logger from here.

### `bot/main.py`
Orchestrates startup: initialises DB, starts the data ingestion loop, strategy engine, AI scorer, and execution engine. Handles graceful shutdown on SIGTERM.

### `bot/data_engine/horizon_client.py`
Thin wrapper around the Stellar Python SDK and Horizon REST API. Handles testnet/mainnet switching, rate limiting, and exponential back-off retries via `tenacity`.

### `bot/data_engine/ingestion.py`
Periodic async tasks that fetch new candles and trades from Horizon and upsert them into PostgreSQL.

### `bot/data_engine/normalization.py`
Cleans raw OHLCV data: fills gaps, detects anomalies, scales price/volume for downstream use.

### `bot/data_engine/models.py`
SQLAlchemy ORM models for: `Candle`, `Trade`, `OrderbookSnapshot`, `Signal`, `Execution`.

### `bot/data_engine/backfill.py`
CLI script to fetch and store historical candles from a configurable start date.

### `bot/strategy_engine/base.py`
Abstract `Strategy` class. All strategies implement `generate_signals(candles: list[Candle]) -> list[Signal]`.

### `bot/strategy_engine/registry.py`
Maps strategy names to classes. Loads active strategies from config at runtime.

### `bot/strategy_engine/signal.py`
`Signal` dataclass: `asset_pair`, `direction` (BUY/SELL), `price`, `timestamp`, `strategy_name`, `confidence`.

### `bot/strategy_engine/strategies/`
Each file is a self-contained strategy. Parameters (periods, thresholds) are loaded from YAML config — no hardcoded values.

### `bot/ai_engine/features.py`
Computes ML features from raw candles: RSI, EMA ratios, MACD histogram, Bollinger %B, volume z-score, etc.

### `bot/ai_engine/trainer.py`
Trains an XGBoost classifier on labeled signal data. Outputs evaluation metrics (precision, recall, ROC-AUC) and saves the model artifact.

### `bot/ai_engine/predictor.py`
Loads a saved model and exposes `score_signal(signal) -> float`. Signals below `MIN_AI_CONFIDENCE` are dropped.

### `bot/ai_engine/monitor.py`
Tracks live prediction score distributions. Alerts when distribution drift exceeds a configured threshold (PSI).

### `bot/ai_engine/retrain.py`
Scheduled job: fetches latest labeled data, retrains model, compares metrics to current production model, promotes if improved.

### `bot/execution_engine/order.py`
`Order` and `Trade` dataclasses with all lifecycle fields.

### `bot/execution_engine/state_machine.py`
Manages order state transitions: `PENDING → SUBMITTED → FILLED | CANCELLED | FAILED`.

### `bot/execution_engine/paper_trader.py`
Simulates fills against a virtual portfolio. Persists paper trades to DB for performance tracking.

### `bot/execution_engine/live_trader.py`
Builds and submits Stellar path-payment / manage-offer transactions. Polls Horizon for fill confirmation.

### `bot/risk_management/position_sizer.py`
Implements fixed-fractional sizing (`MAX_POSITION_PCT`) and optional Kelly Criterion sizing.

### `bot/risk_management/stop_loss.py`
Attaches stop-loss and take-profit prices to each order. Monitors open positions and triggers close orders.

### `bot/risk_management/circuit_breaker.py`
Monitors portfolio drawdown and daily PnL. Halts all trading when limits are breached.

### `bot/risk_management/alerts.py`
Sends Slack webhook notifications when any risk threshold is breached.

### `bot/backtesting/engine.py`
Event-driven loop: feeds historical candles through strategy → AI → risk → simulated execution. Tracks portfolio state throughout.

### `bot/backtesting/metrics.py`
Calculates: win rate, Sharpe ratio, max drawdown, total return, profit factor, average R:R.

### `bot/backtesting/report.py`
Generates an HTML report with equity curve chart and metrics table.

### `bot/backtesting/cli.py`
CLI: `python -m bot.backtesting.cli --strategy ema --start 2024-01-01 --end 2024-12-31`

### `api/main.py`
FastAPI app factory. Registers routers, CORS middleware, rate limiter, and startup/shutdown events.

### `api/auth.py`
Issues and validates JWT tokens. All protected endpoints use the `get_current_user` dependency.

### `api/routers/ws.py`
WebSocket endpoints for live signal and trade streams. Broadcasts events from an internal pub/sub channel.

### `contracts/src/trade_executor.rs`
Soroban contract that executes a DEX swap on-chain given asset pair, amount, and minimum price.

### `contracts/src/stop_loss.rs`
Soroban contract that monitors price and triggers a close transaction when stop price is breached.

---

## Data Flow

```
1. Horizon API  ──▶  Data Engine  ──▶  PostgreSQL
                          │
2.                  Strategy Engine  (reads candles from DB)
                          │ raw signals
3.                    AI Engine  (scores each signal)
                          │ scored signals
4.                  Risk Management  (validates size, limits)
                          │ approved orders
5.                 Execution Engine  (paper or live)
                          │ fills
6.                    PostgreSQL  ──▶  API  ──▶  Frontend
```

---

## Development Phases

| Phase | Focus | Key Deliverables |
|---|---|---|
| 1 | Data + Backtesting | Data pipeline, strategy engine, backtest engine |
| 2 | AI Integration | Feature engineering, model training, signal scoring |
| 3 | Paper Trading | Full pipeline live with virtual portfolio |
| 4 | Live Execution | Controlled live trading with all risk limits active |

---

## Quick Start

```bash
# 1. Clone
git clone https://github.com/soyaya/Stellar-AI-Trading-Bot.git
cd Stellar-AI-Trading-Bot

# 2. Configure
cp .env.example .env
# Edit .env with your Stellar testnet keypair and DB credentials

# 3. Start local stack
docker-compose up --build

# 4. (Optional) Install Python deps for local development
pip install -e ".[dev]"
pre-commit install

# 5. Run a backtest
make backtest ARGS="--strategy ema --start 2024-01-01 --end 2024-12-31"
```

API docs available at `http://localhost:8000/docs` once the API container is running.

---

## Environment Variables

See [`.env.example`](.env.example) for the full list with descriptions.

| Variable | Required | Description |
|---|---|---|
| `STELLAR_NETWORK` | ✅ | `testnet` or `mainnet` |
| `STELLAR_SECRET_KEY` | ✅ | Trading keypair secret key |
| `DATABASE_URL` | ✅ | PostgreSQL connection string |
| `REDIS_URL` | ✅ | Redis connection string |
| `API_SECRET_KEY` | ✅ | JWT signing secret |
| `MIN_AI_CONFIDENCE` | ✅ | Minimum AI score to pass a signal (0–1) |
| `MAX_POSITION_PCT` | ✅ | Max portfolio % per trade |
| `MAX_DRAWDOWN_PCT` | ✅ | Drawdown % that halts trading |
| `SLACK_WEBHOOK_URL` | ⬜ | Slack alerts webhook |

---

## Running Tests

```bash
# All tests with coverage
make test

# Unit tests only
pytest tests/unit/ -v

# Integration tests (requires running DB)
pytest tests/integration/ -v
```

---

## Contributing

1. Pick an issue from the [issue tracker](https://github.com/soyaya/Stellar-AI-Trading-Bot/issues)
2. Create a branch: `git checkout -b feat/your-feature`
3. Write code + tests
4. Run `make lint` and `make test`
5. Open a pull request against `main`

See [CONTRIBUTING.md](docs/CONTRIBUTING.md) for full guidelines.

---

## Roadmap

- [ ] Advanced deep-learning models (LSTM, Transformer)
- [ ] Fully automated on-chain execution via Soroban
- [ ] Cross-market strategies (multi-DEX)
- [ ] Public signal subscription API
- [ ] Mobile push notifications

---

## License

MIT — see [LICENSE](LICENSE).
