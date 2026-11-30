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

.PHONY: update-template
update-template: ## Update the project from python-template (commit your changes first)
	uvx copier update --trust $(COPIER_ARGS)
	uv lock
	@if grep -rIln '^<<<<<<< ' --exclude-dir=.git --exclude-dir=.venv . ; then \
		echo 'Resolve the conflicts above, then run make check'; exit 1; \
	fi
	@echo 'Review git diff, then run make check and commit'
