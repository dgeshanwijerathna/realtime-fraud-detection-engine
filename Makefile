.PHONY: help build run-api run-worker test lint fmt tidy clean up down reset logs ps topics

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "%-12s %s\n", $$1, $$2}'

build: ## Build api and worker binaries
	go build -o bin/api ./cmd/api
	go build -o bin/worker ./cmd/worker

run-api: ## Run the API locally
	go run ./cmd/api

run-worker: ## Run the worker locally
	go run ./cmd/worker

test: ## Run tests with race detector and coverage
	go test -race -cover ./...

lint: ## Run golangci-lint
	golangci-lint run ./...

fmt: ## Format code
	golangci-lint fmt

tidy: ## Clean up go.mod/go.sum
	go mod tidy

clean: ## Remove build output
	rm -rf bin/

up: ## Start local infrastructure and wait until healthy
	docker compose up -d --wait

down: ## Stop local infrastructure (keeps data)
	docker compose down

reset: ## Stop local infrastructure and delete its data volumes
	docker compose down -v

logs: ## Follow logs of all services
	docker compose logs -f

ps: ## Show status of local services
	docker compose ps

topics: ## Describe Kafka topics
	docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --describe
