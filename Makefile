.PHONY: help build run-api run-worker test lint fmt tidy clean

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