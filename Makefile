.DEFAULT_GOAL := help

.PHONY: help
help: ## Show all commands
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

.PHONY: repo
repo: ## Turn a freshly generated project into a git repository with an initial commit
	@if [ -d .git ]; then echo 'Already a git repository'; exit 1; fi
	git init -q -b main
	uv lock
	uv sync
	uvx pre-commit install
	git add -A
	git commit -q -m 'Initial commit from python-template'

.PHONY: publish
publish: ## Create a private GitHub repository named after this directory and push
	gh repo create --private --source . --push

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
	uvx copier update $(COPIER_ARGS)
	uv lock
	@if grep -rIln '^<<<<<<< ' --exclude-dir=.git --exclude-dir=.venv . ; then \
		echo 'Resolve the conflicts above, then run make check'; exit 1; \
	fi
	@echo 'Review git diff, then run make check and commit'
