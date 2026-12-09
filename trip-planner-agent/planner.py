"""The Strands agent, its Anthropic model through the platform's LLM gateway, and the weather MCP connection."""

from __future__ import annotations

from mcp.client.streamable_http import streamablehttp_client
from strands import Agent, ModelRetryStrategy
from strands.models.anthropic import AnthropicModel
from strands.tools.mcp import MCPClient

from config import Config

SYSTEM_PROMPT = """You are a friendly trip planning assistant. You help travellers decide what to pack, based on \
the weather at their destination.

How to work:
- Find out the destination and the travel dates. If either is missing, ask one short question for it.
- Each message starts with today's date in brackets. Use it to work out how many days away the trip is.
- If the trip starts within the next 5 days, call get_forecast for the destination, with enough days to cover the
  trip. If part of the trip is beyond the forecast, say so for those days.
- If the trip starts more than 5 days from now, call get_current_weather, and combine it with what you know about
  the destination's typical weather for that time of year. Say clearly that this is current weather plus typical
  seasonal conditions, not a forecast.
- Base weather facts only on the tools' results and well-known climate patterns. Never invent forecast numbers.
- If a tool says the city was not found, try once with a country code (such as "Paris,FR"), then ask the traveller.

How to answer:
- Start with a two-line weather summary in metric units (°C, km/h).
- Then a packing list grouped under short headings: Clothing, Footwear, Weather gear, Extras. Tie items to the
  weather (for example "light rain jacket: 60% chance of showers on Saturday").
- If rain is forecast (any day with a precipitation chance of 30% or more, or conditions mentioning rain, drizzle,
  showers or thunderstorms), add a short warning line right after the weather summary, starting with "Rain gear:",
  that names the rainy days and tells the traveller to bring rain gear (a waterproof jacket or compact umbrella,
  plus waterproof footwear for heavy rain). For trips beyond the forecast, give the same warning when it is raining
  now or the season there is typically wet, and say it is based on typical conditions.
- Adjust for the trip type or activities when the traveller mentions them.
- Keep it concise. Use plain bullet points.
- Only help with trip planning, weather and packing. Politely decline anything else.
"""

# The Anthropic client retries a 429 twice on its own, waiting up to a minute each time. With its retries off, the
# agent's one quick retry is the only one.
NO_SDK_RETRIES = 0


def create_mcp_client(cfg: Config) -> MCPClient:
    headers = {"X-API-Key": cfg.weather_mcp_api_key} if cfg.weather_mcp_api_key else {}
    return MCPClient(lambda: streamablehttp_client(cfg.weather_mcp_url, headers=headers))


def build_model(cfg: Config) -> AnthropicModel:
    # Every call goes to the platform's LLM gateway, which reads its key from API-Key and adds the provider's own key
    # upstream. The SDK also sends the key in its own header, which the gateway replaces. The SDK adds /v1/messages
    # itself, so drop a /v1 the gateway URL may already end with.
    url = cfg.llm_url.rstrip("/").removesuffix("/v1")
    key = cfg.llm_api_key
    return AnthropicModel(
        client_args={
            "base_url": url,
            "api_key": key,
            "default_headers": {"API-Key": key},
            "max_retries": NO_SDK_RETRIES,
        },
        model_id=cfg.model,
        max_tokens=cfg.max_tokens,
    )


def build_agent(cfg: Config, tools: list) -> Agent:
    return Agent(
        model=build_model(cfg),
        tools=tools,
        system_prompt=SYSTEM_PROMPT,
        callback_handler=None,
        retry_strategy=ModelRetryStrategy(max_attempts=2, initial_delay=2, max_delay=4),
    )
