# LeetCode Solutions in Python

My solutions to [LeetCode](https://leetcode.com/) problems written in Python.

<<<<<<< before updating
## Project Structure

Each problem is a separate module with its own test file.
=======
## Development

Requires [uv](https://docs.astral.sh/uv/) and Python 3.15.
>>>>>>> after updating

```text
src/leetcode_python/
├── p0001_two_sum.py
├── p0002_add_two_numbers.py
└── ...
tests/
├── test_p0001_two_sum.py
└── ...
```

## Development

Requires [uv](https://docs.astral.sh/uv/) and Python 3.15.

```bash
make setup   # dependencies and git hooks
make check   # format, lint, types, tests
make help    # all commands
```

<<<<<<< before updating
Run tests for a single problem:
=======
The project is generated from the `python-template` [copier](https://copier.readthedocs.io) template. To update it to the latest template version:
>>>>>>> after updating

```bash
uv run pytest tests/test_p0001_two_sum.py
```

Checks: Ruff (lint and format), mypy (strict), pytest. They run in pre-commit and in GitHub Actions; dependencies are updated by Renovate.

The project is generated from the `python-template` copier template. To update it to the latest template version:

```bash
make update-template
```
