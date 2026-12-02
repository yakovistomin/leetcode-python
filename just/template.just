# Template-owned recipes: `just update-template` overwrites this file, so don't edit it here.
# Add project recipes to the justfile; override a recipe from this file there only on purpose, with a comment.

set default-list
set positional-arguments
set allow-duplicate-recipes

# Initialize a freshly generated project: git, uv.lock, hooks, first commit
[group('project')]
bootstrap:
    @if [ -d .git ]; then echo 'Already a git repository'; exit 1; fi
    git init -q -b main
    uv lock
    uv sync
    uvx pre-commit install
    git add -A
    git commit -q -m 'Initial commit from python-template'

# Install dependencies and git hooks
[group('project')]
setup:
    uv sync
    uvx pre-commit install

# Upgrade all dependencies in uv.lock
[group('project')]
upgrade:
    uv lock --upgrade

# Update the project from python-template (commit your changes first)
[group('project')]
update-template:
    uvx copier update ${COPIER_ARGS:-}
    uv lock
    @if grep -rIln '^<<<<<<< ' --exclude-dir=.git --exclude-dir=.venv . ; then echo 'Resolve the conflicts above, then run just check'; exit 1; fi
    @echo 'Review git diff, then run just check and commit'

# Create a private GitHub repository named after this directory and push
[group('project')]
publish:
    gh repo create --private --source . --push

# Run all checks: format, lint, types, tests (`lint`, `test`, `--verbose` narrow or widen them)
[group('quality')]
check *args:
    scripts/check.sh "$@"

# Run linters and type checks only
[group('quality')]
lint:
    scripts/check.sh lint

# Format code and apply safe lint fixes
[group('quality')]
fmt:
    uv run ruff format .
    uv run ruff check --fix .

# Run tests; arguments go to pytest
[group('quality')]
test *args:
    uv run pytest "$@"
