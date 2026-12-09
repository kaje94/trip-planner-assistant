# Trip Planner Assistant

Tell the assistant where and when you're travelling, and it suggests what to pack based on the weather there.

- `weather-mcp/`: a Ballerina MCP server with two tools that call [OpenWeatherMap](https://openweathermap.org/api):
  - `get_current_weather(city)`: the weather right now.
  - `get_forecast(city, days)`: a daily summary for up to 5 days.
- `trip-planner-agent/`: a Python chat agent (Strands + Anthropic) that uses those tools to build a packing list.

Both run on Choreo Cloud. `AGENTS.md` describes how they are deployed and wired together.

## Chat API

```
POST /chat
{"message": "I'm going to Lisbon from Friday to Monday. What should I pack?", "session_id": "optional"}
-> {"response": "...", "session_id": "..."}
```

## Configuration

| Component | Setting | Source |
| --- | --- | --- |
| `weather-mcp` | `openWeatherApiKey` | Secret configurable, set per environment |
| `weather-mcp` | `port` | Default `9090` |
| `trip-planner-agent` | `LLM_PROVIDER_URL`, `LLM_PROVIDER_API_KEY` | Injected by the LLM binding `LLM_PROVIDER` |
| `trip-planner-agent` | `WEATHER_MCP_URL`, `WEATHER_MCP_API_KEY` | Injected by the MCP binding `WEATHER_MCP` |
| `trip-planner-agent` | `MODEL` | Optional, default `claude-sonnet-5-5` |
