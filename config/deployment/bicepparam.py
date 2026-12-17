"""Render composed deployment parameters as a Bicep parameters file (main.bicepparam).

Parameters the Bicep entry point does not declare are dropped. The VM admin password
is read from the azd environment rather than written into the generated file.
"""

from __future__ import annotations

import re
from pathlib import Path
from typing import Any, Mapping

_PARAM_DECLARATION = re.compile(r"^param\s+(\w+)\s+(\S+)", re.MULTILINE)
_IDENTIFIER = re.compile(r"[A-Za-z_]\w*")
_PLACEHOLDER = re.compile(r"\$\{([A-Z0-9_]+)(?:=([^}]*))?\}")
_ENVIRONMENT_READS = {"vmAdminPassword": ("VM_ADMIN_PASSWORD", "")}


def declared_parameters(bicep_file: Path) -> dict[str, str]:
    return {name: kind for name, kind in _PARAM_DECLARATION.findall(bicep_file.read_text(encoding="utf-8"))}


def render_bicepparam(parameters: Mapping[str, Any], declared: Mapping[str, str], bicep_module: str = "./main.bicep") -> str:
    lines = [f"using '{bicep_module}'", ""]
    for name, entry in parameters.items():
        if name not in declared:
            continue
        lines.append(f"param {name} = {_render_parameter(name, entry['value'], declared[name])}")
    return "\n".join(lines) + "\n"


def _render_parameter(name: str, value: Any, kind: str) -> str:
    if name in _ENVIRONMENT_READS:
        variable, default = _ENVIRONMENT_READS[name]
        return f"readEnvironmentVariable('{variable}', '{default}')"
    is_string = kind.rstrip("?") == "string"
    if isinstance(value, str):
        if _PLACEHOLDER.search(value):
            return _string_expression(value, is_string)
        return _literal(_coerce(value, kind))
    return _literal(value)


def _coerce(text: str, kind: str) -> Any:
    # azd turned JSON string values into typed parameters; keep that behavior for literals.
    if kind.rstrip("?") == "string":
        return text
    if text in ("true", "false"):
        return text == "true"
    if text == "null":
        return None
    if kind.rstrip("?") == "int" and re.fullmatch(r"-?\d+", text):
        return int(text)
    return text


def _string_expression(text: str, is_string: bool) -> str:
    matches = list(_PLACEHOLDER.finditer(text))
    if len(matches) == 1 and matches[0].span() == (0, len(text)):
        expression = _environment_read(matches[0], is_string)
        return expression if is_string else f"json({expression})"
    parts = []
    position = 0
    for match in matches:
        parts.append(_escape(text[position:match.start()]))
        parts.append("${" + _environment_read(match, True) + "}")
        position = match.end()
    parts.append(_escape(text[position:]))
    return "'" + "".join(parts) + "'"


def _environment_read(match: re.Match[str], is_string: bool) -> str:
    # Mirror azd: an unset bare ${VAR} is an empty string. Non-string values fail at compile time.
    variable, default = match.group(1), match.group(2)
    if default is None:
        return f"readEnvironmentVariable('{variable}', '')" if is_string else f"readEnvironmentVariable('{variable}')"
    return f"readEnvironmentVariable('{variable}', {_quote(default)})"


def _literal(value: Any, depth: int = 0) -> str:
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, str):
        return _string_expression(value, True) if _PLACEHOLDER.search(value) else _quote(value)
    pad = "  " * (depth + 1)
    close = "  " * depth
    if isinstance(value, list):
        if not value:
            return "[]"
        items = "".join(f"{pad}{_literal(item, depth + 1)}\n" for item in value)
        return f"[\n{items}{close}]"
    if not value:
        return "{}"
    properties = "".join(f"{pad}{_key(key)}: {_literal(item, depth + 1)}\n" for key, item in value.items())
    return f"{{\n{properties}{close}}}"


def _quote(text: str) -> str:
    return f"'{_escape(text)}'"


def _escape(text: str) -> str:
    return (
        text.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("\n", "\\n")
        .replace("\r", "\\r")
        .replace("\t", "\\t")
        .replace("${", "\\${")
    )


def _key(key: str) -> str:
    return key if _IDENTIFIER.fullmatch(key) else _quote(key)
