"""Agent configuration, read from the environment at startup.

On Choreo Cloud the variables come from the agent's bindings:
- LLM binding LLM_PROVIDER injects LLM_PROVIDER_URL and LLM_PROVIDER_API_KEY.
- MCP binding WEATHER_MCP injects WEATHER_MCP_URL and WEATHER_MCP_API_KEY.
The agent starts without them and answers 503 until they arrive.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from urllib.parse import urlparse

DEFAULT_MODEL = "claude-sonnet-5-5"


def _url(name: str) -> str | None:
    value = os.environ.get(name, "").strip()
    if not value:
        return None
    parsed = urlparse(value)
    if (
        parsed.scheme not in {"http", "https"}
        or not parsed.hostname
        or parsed.username
        or parsed.password
        or parsed.query
        or parsed.fragment
    ):
        raise RuntimeError(f"{name} must be an HTTP(S) URL without credentials, query, or fragment")
    return value


def _positive_int(name: str, default: int) -> int:
    value = os.environ.get(name, str(default))
    if not value.isdigit() or int(value) < 1:
        raise RuntimeError(f"{name} must be a positive whole number")
    return int(value)


@dataclass(frozen=True)
class Config:
    llm_url: str | None
    llm_api_key: str
    weather_mcp_url: str | None
    weather_mcp_api_key: str
    model: str
    max_tokens: int

    @property
    def llm_ready(self) -> bool:
        return bool(self.llm_url and self.llm_api_key)

    @classmethod
    def from_env(cls) -> "Config":
        return cls(
            llm_url=_url("LLM_PROVIDER_URL"),
            llm_api_key=os.environ.get("LLM_PROVIDER_API_KEY", ""),
            weather_mcp_url=_url("WEATHER_MCP_URL"),
            weather_mcp_api_key=os.environ.get("WEATHER_MCP_API_KEY", ""),
            model=os.environ.get("MODEL", DEFAULT_MODEL),
            max_tokens=_positive_int("MAX_TOKENS", 4096),
        )
