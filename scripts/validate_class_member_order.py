from __future__ import annotations

import ast
import sys
from enum import IntEnum
from pathlib import Path


class Section(IntEnum):
    CLASS_ATTRIBUTE = 1
    INIT = 2
    MAGIC_METHOD = 3
    PROPERTY = 4
    PUBLIC_METHOD = 5
    PRIVATE_METHOD = 6


PROPERTY_DECORATORS = {
    'property',
    'cached_property',
}


def main() -> int:
    failed = False

    for filename in sys.argv[1:]:
        path = Path(filename)

        if path.suffix != '.py':
            continue

        errors = validate_file(path)

        for error in errors:
            sys.stderr.write(f'{error}\n')

        failed = failed or bool(errors)

    return 1 if failed else 0


def validate_file(path: Path) -> list[str]:
    try:
        tree = ast.parse(path.read_text(), filename=str(path))
    except SyntaxError as exc:
        return [f'{path}:{exc.lineno}: syntax error: {exc.msg}']

    errors: list[str] = []

    for node in ast.walk(tree):
        if isinstance(node, ast.ClassDef):
            errors.extend(validate_class(path, node))

    return errors


def validate_class(path: Path, class_node: ast.ClassDef) -> list[str]:
    errors: list[str] = []

    previous_section: Section | None = None
    previous_name: str | None = None

    for item in class_node.body:
        section = get_section(item)

        if section is None:
            continue

        name = get_member_name(item)

        if previous_section is not None and section < previous_section:
            errors.append(
                f'{path}:{item.lineno}: class {class_node.name}: '
                f'{name!r} is in wrong order. '
                f'Expected after {previous_name!r}. '
                f'Order: class attrs -> __init__ -> magic methods -> '
                f'properties -> public methods -> private methods.'
            )

        previous_section = section
        previous_name = name

    return errors


def get_section(node: ast.stmt) -> Section | None:
    if isinstance(node, ast.Assign | ast.AnnAssign):
        return Section.CLASS_ATTRIBUTE

    if not isinstance(node, ast.FunctionDef | ast.AsyncFunctionDef):
        return None

    name = node.name

    if name == '__init__':
        return Section.INIT

    if is_magic_method(name):
        return Section.MAGIC_METHOD

    if has_property_decorator(node):
        return Section.PROPERTY

    if name.startswith('_'):
        return Section.PRIVATE_METHOD

    return Section.PUBLIC_METHOD


def get_member_name(node: ast.stmt) -> str:
    if isinstance(node, ast.FunctionDef | ast.AsyncFunctionDef):
        return node.name

    if isinstance(node, ast.AnnAssign):
        return ast.unparse(node.target)

    if isinstance(node, ast.Assign):
        return ', '.join(ast.unparse(target) for target in node.targets)

    return type(node).__name__


def is_magic_method(name: str) -> bool:
    return name.startswith('__') and name.endswith('__')


def has_property_decorator(node: ast.FunctionDef | ast.AsyncFunctionDef) -> bool:
    for decorator in node.decorator_list:
        decorator_name = get_decorator_name(decorator)

        if decorator_name in PROPERTY_DECORATORS:
            return True

    return False


def get_decorator_name(node: ast.expr) -> str | None:
    if isinstance(node, ast.Name):
        return node.id

    if isinstance(node, ast.Attribute):
        return node.attr

    if isinstance(node, ast.Call):
        return get_decorator_name(node.func)

    return None


if __name__ == '__main__':
    raise SystemExit(main())
