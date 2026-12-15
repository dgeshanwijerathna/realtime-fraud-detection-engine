# Real-Time Transaction Fraud Detection Engine

[![CI](https://github.com/dgeshanwijerathna/realtime-fraud-detection-engine/actions/workflows/ci.yml/badge.svg)](https://github.com/dgeshanwijerathna/realtime-fraud-detection-engine/actions/workflows/ci.yml)
[![Go Version](https://img.shields.io/github/go-mod/go-version/dgeshanwijerathna/realtime-fraud-detection-engine)](go.mod)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

A real-time transaction fraud detection engine built with Go, Kafka, Redis and PostgreSQL. It accepts transactions over HTTP, streams them through Kafka, and flags suspicious activity with a Redis sliding-window velocity check.

> **Status:** early development. The project skeleton, tooling and CI are in place. The features below are being built phase by phase (see [Roadmap](#roadmap)).

## How it works

```mermaid
flowchart LR
    C[Client] -->|POST /transactions| API[API service<br/>Go + Gin]
    API -->|202 Accepted| C
    API -->|publish| K[(Kafka<br/>topic: transactions<br/>3 partitions)]
    K -->|consume<br/>group: fraud-workers| W[Worker service]
    W -->|sliding window| R[(Redis ZSET)]
    W -->|store result| P[(PostgreSQL)]
```

1. **Ingest:** the API validates the transaction, publishes it to Kafka and immediately returns `202 Accepted`. Target: p99 latency under 10 ms.
2. **Process:** workers in the `fraud-workers` consumer group read from the `transactions` topic (3 partitions) with at-least-once delivery.
3. **Detect:** each account's transactions are tracked in a Redis sorted set. More than **3 transactions within 60 seconds** marks the transaction as `FLAGGED`.
4. **Persist:** transactions and their fraud status are saved to PostgreSQL.

## Tech stack

| Area | Technology |
| --- | --- |
| Language | Go 1.27 |
| HTTP API | Gin |
| Messaging | Apache Kafka |
| Fraud window | Redis (sorted set sliding window) |
| Database | PostgreSQL + GORM |
| Local infrastructure | Docker Compose |
| Linting | golangci-lint v2 |
| CI | GitHub Actions |

## Project layout

```
.
├── cmd/
│   ├── api/          # HTTP API entry point (main package)
│   └── worker/       # Kafka consumer / fraud worker entry point
├── internal/         # Private application code (not importable by other modules)
├── build/            # Dockerfiles and build assets
├── .github/          # CI workflow, issue and PR templates
├── .env.example      # Template for local environment variables
├── .golangci.yml     # Linter configuration
└── Makefile          # Common development commands
```

## Getting started

### Prerequisites

- [Go](https://go.dev/dl/) 1.27.3 or newer
- [Docker](https://docs.docker.com/get-docker/) with Docker Compose
- [golangci-lint](https://golangci-lint.run/welcome/install/) v2
- GNU Make

### Setup

```sh
git clone https://github.com/dgeshanwijerathna/realtime-fraud-detection-engine.git
cd realtime-fraud-detection-engine
cp .env.example .env
make help
```

### Local infrastructure

Kafka, Redis and PostgreSQL run locally with Docker Compose (see [`docker-compose.yml`](docker-compose.yml)). Compose reads its settings from `.env`, so create it first.

```sh
cp .env.example .env   # skip if you already have one
make up                # start everything and wait until healthy
make ps                # check that every service is running
```

| Service | Container | Host port | Purpose |
| --- | --- | --- | --- |
| PostgreSQL 17 | `fde-postgres` | `5432` | Stores transactions and fraud results |
| Redis 7.4 | `fde-redis` | `6379` | Sliding-window fraud check |
| Kafka 4.1 (KRaft) | `fde-kafka` | `9094` | Transaction stream (no ZooKeeper) |
| Kafka init | `fde-kafka-init` | | One-shot job that creates the `transactions` topic, then exits |
| Kafka UI | `kafka-ui` | `8080` | Web UI for browsing topics and messages |

Apps on your machine connect to Kafka on `localhost:9094`. Containers inside the Compose network use `kafka:9092`.

To verify that the topic exists with 3 partitions:

```sh
make topics
```

Data is kept in named Docker volumes between restarts.

```sh
make logs    # follow logs from all services
make down    # stop everything, keep data
make reset   # stop everything and delete all data
```

### Configuration

All configuration comes from environment variables. Copy `.env.example` to `.env` and adjust the values. `.env` is git-ignored, so never commit it.

| Variable | Default | Description |
| --- | --- | --- |
| `APP_ENV` | `development` | Runtime environment |
| `LOG_LEVEL` | `debug` | Log level |
| `API_PORT` | `8080` | Port the API listens on |
| `GIN_MODE` | `debug` | Gin mode (`debug` or `release`) |
| `API_SHUTDOWN_TIMEOUT` | `10s` | Graceful shutdown timeout |
| `KAFKA_BROKERS` | `localhost:9094` | Comma-separated Kafka brokers |
| `KAFKA_TOPIC` | `transactions` | Topic for incoming transactions |
| `KAFKA_CONSUMER_GROUP` | `fraud-workers` | Worker consumer group |
| `REDIS_ADDR` | `localhost:6379` | Redis address |
| `REDIS_PASSWORD` | _(empty)_ | Redis password |
| `REDIS_DB` | `0` | Redis database number |
| `FRAUD_WINDOW` | `60s` | Sliding window length |
| `FRAUD_THRESHOLD` | `3` | Max transactions allowed in the window |
| `POSTGRES_HOST` | `localhost` | PostgreSQL host |
| `POSTGRES_PORT` | `5432` | PostgreSQL port |
| `POSTGRES_USER` | `fraud` | PostgreSQL user |
| `POSTGRES_PASSWORD` | `change-me` | PostgreSQL password |
| `POSTGRES_DB` | `fraud_detection` | PostgreSQL database |
| `POSTGRES_SSLMODE` | `disable` | PostgreSQL SSL mode |

### Make targets

| Command | Description |
| --- | --- |
| `make help` | Show available commands |
| `make build` | Build the `api` and `worker` binaries into `bin/` |
| `make run-api` | Run the API locally |
| `make run-worker` | Run the worker locally |
| `make test` | Run tests with the race detector and coverage |
| `make lint` | Run golangci-lint |
| `make fmt` | Format code |
| `make tidy` | Clean up `go.mod` / `go.sum` |
| `make clean` | Remove build output |
| `make up` | Start local infrastructure and wait until healthy |
| `make down` | Stop local infrastructure (keeps data) |
| `make reset` | Stop local infrastructure and delete its data volumes |
| `make logs` | Follow logs of all services |
| `make ps` | Show status of local services |
| `make topics` | Describe Kafka topics |

## Continuous integration

Every pull request and push to `main` or `develop` runs the [CI workflow](.github/workflows/ci.yml) with three jobs:

- **Lint:** golangci-lint with the rules in `.golangci.yml`
- **Build:** checks that `go.mod` is tidy and that everything compiles
- **Test:** `go test -race` with coverage

## Roadmap

- [x] Project setup: layout, tooling, CI
- [x] Local infrastructure with Docker Compose (Kafka, Redis, PostgreSQL)
- [ ] HTTP API: `POST /transactions` returning `202 Accepted`
- [ ] Kafka producer
- [ ] Kafka consumer (worker)
- [ ] Redis sliding-window fraud check
- [ ] PostgreSQL persistence with GORM
- [ ] Resilience: retries, graceful shutdown, at-least-once delivery
- [ ] Testing and load testing (p99 < 10 ms)

## License

This project is licensed under the [MIT License](LICENSE).
