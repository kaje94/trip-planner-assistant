# Trip Planner Assistant

A chat agent that suggests what to pack for a trip. It looks up the destination's weather through a weather MCP
server that calls OpenWeatherMap. For trips within the next 5 days it uses the forecast; for later trips it uses the
current weather plus typical seasonal conditions. All temperatures are metric.

## Components

| Component | Path | Kind |
| --- | --- | --- |
| `weather-mcp` | `weather-mcp/` | MCP integration (Ballerina, `wso2-integrator`, `/mcp`) |
| `trip-planner-agent` | `trip-planner-agent/` | Agent (Python 3.12, chat interface) |

`trip-planner-agent` calls `weather-mcp` through the MCP binding `WEATHER_MCP`, and Anthropic through the LLM binding
`LLM_PROVIDER` on the provider `it-helpdesk-anthropic`.

Organization `tooling-team`, project `trip-planner`, environment `development`.

## Steps

1. **Create the MCP integration.**
   `choreo intg integration create weather-mcp --project trip-planner --type mcp-server --runtime wso2-integrator --repo https://github.com/kaje94/trip-planner-assistant --branch main --path weather-mcp`
   **Done when** `choreo intg integration build list <id>` shows its first build succeeded.
2. **Create the agent.**
   `choreo am agent create trip-planner-agent --repo https://github.com/kaje94/trip-planner-assistant --branch main --path trip-planner-agent --language python --language-version 3.12 --run-command "python main.py"`
   **Done when** `choreo am agent deployment show trip-planner-agent` reports it deployed.
3. **Deploy the MCP integration** to `development`.
   **Done when** `choreo intg integration deployment show <id>` reports it running.
4. **Set the OpenWeatherMap key** (the user runs the export pair):
   `export CHOREO_INTG_OPENWEATHER_API_KEY=<your-api-key>`
   `choreo intg integration configurable update <id> --env development --configurable tripplanner.weather_mcp.openWeatherApiKey --secret-variable CHOREO_INTG_OPENWEATHER_API_KEY --wait`
   **Done when** the deployment is running with the configurable set.
5. **Bind the LLM provider.**
   `choreo am agent llm create trip-planner-agent --name LLM_PROVIDER --provider it-helpdesk-anthropic`
   **Done when** `choreo am agent llm list trip-planner-agent` lists `LLM_PROVIDER`.
6. **Bind the weather MCP proxy** once it is `Deployed` in `development`.
   `choreo am agent mcp create trip-planner-agent --name WEATHER_MCP --proxy <proxy-id>`
   **Done when** the agent's MCP bindings list `WEATHER_MCP`.
7. **Deploy the agent again** so the bindings take effect.
   **Done when** `choreo am agent chat trip-planner-agent` answers a packing question with real weather.

## Change

This app runs on Choreo Cloud. A change request is done when the change is live: commit and push it, then for each
changed component run `build run` and deploy with the `choreo` CLI (`choreo am agent build run <agent>`, then
`choreo am agent deploy <agent>`; `choreo intg integration build run <integration>`, then `choreo intg integration
deploy <integration> --build <build>`), then check it: a chat for the agent. A push alone deploys nothing.
