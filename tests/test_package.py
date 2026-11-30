from __future__ import annotations

import importlib


def test_package_imports() -> None:
    module = importlib.import_module('leetcode_python')

    assert module.__name__ == 'leetcode_python'
