from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Callable
from .providers import Principal


@dataclass(frozen=True)
class ToolSpec:
    name: str
    roles: frozenset[str]
    requires_confirmation: bool
    handler: Callable[[dict[str, Any]], dict[str, Any]]


class SecureToolRegistry:
    def __init__(self) -> None:
        self._tools: dict[str, ToolSpec] = {}

    def register(self, spec: ToolSpec) -> None:
        self._tools[spec.name] = spec

    def execute(self, name: str, arguments: dict[str, Any], principal: Principal, confirmed: bool = False) -> dict[str, Any]:
        if name not in self._tools:
            raise KeyError(f"Unknown tool: {name}")
        spec = self._tools[name]
        if not spec.roles.intersection(principal.roles):
            raise PermissionError("Principal is not authorized for this tool")
        if spec.requires_confirmation and not confirmed:
            return {"status": "confirmation_required", "tool": name}
        return {"status": "executed", "tool": name, "result": spec.handler(arguments)}
