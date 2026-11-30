.DEFAULT_GOAL := help

.PHONY: help
help: ## Show all commands
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

.PHONY: setup
setup: ## Install dependencies and git hooks
	uv sync
	uvx pre-commit install

.PHONY: check
check: ## Run all checks (format, lint, types, tests)
	scripts/check.sh

.PHONY: lint
lint: ## Run linters and type checks only
	scripts/check.sh lint

.PHONY: fmt
fmt: ## Format code and apply safe lint fixes
	uv run ruff format .
	uv run ruff check --fix .

.PHONY: test
test: ## Run tests
	uv run pytest

.PHONY: lock
lock: ## Upgrade all dependencies in uv.lock
	uv lock --upgrade
