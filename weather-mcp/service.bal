import ballerina/mcp;

configurable int port = 9090;

const int MAX_FORECAST_DAYS = 5;

listener mcp:StreamableHttpListener weatherListener = check new (port);

// Stateless, so any replica can answer any request.
@mcp:StreamableHttpServiceConfig {
    info: {
        name: "Weather MCP Server",
        version: "0.1.0"
    },
    sessionMode: mcp:STATELESS,
    options: {
        instructions: "Current weather and a 5-day daily forecast for any city, from OpenWeatherMap. Metric units."
    }
}
service mcp:StreamableHttpService /mcp on weatherListener {

    # Get the weather at a city right now.
    #
    # + city - City name, optionally with a two-letter country code, such as "Lisbon" or "Portland,US"
    # + return - The current conditions, temperature in °C, humidity and wind
    remote function get_current_weather(string city) returns CurrentWeather|error {
        string q = check normalizeCity(city);
        OwmCurrent w = check fetchCurrent(q);
        return {
            location: location(w.name, w.sys.country),
            localTime: string:'join(" ", ...localDateTime(w.dt, w.timezone)),
            conditions: w.weather.length() > 0 ? w.weather[0].description : "unknown",
            temperatureC: round1(w.main.temp),
            feelsLikeC: round1(w.main.feels_like),
            humidityPercent: w.main.humidity,
            windKmh: toKmh(w.wind.speed)
        };
    }

    # Get a daily weather forecast for a city, up to 5 days ahead, starting today.
    #
    # + city - City name, optionally with a two-letter country code, such as "Lisbon" or "Portland,US"
    # + days - How many days to return, 1 to 5 (default 5)
    # + return - One summary per local day: low and high in °C, conditions, chance of precipitation and wind
    remote function get_forecast(string city, int days = 5) returns Forecast|error {
        string q = check normalizeCity(city);
        if days < 1 || days > MAX_FORECAST_DAYS {
            return error(string `days must be between 1 and ${MAX_FORECAST_DAYS}`);
        }
        OwmForecast f = check fetchForecast(q);
        return {
            location: location(f.city.name, f.city.country),
            days: summarizeDays(f.list, f.city.timezone, days)
        };
    }
}

// Groups 3-hourly forecast entries into local days, in date order.
isolated function summarizeDays(OwmForecastItem[] items, int offsetSeconds, int maxDays) returns DailyForecast[] {
    map<DailyForecast> byDate = {};
    map<string[]> conditionsByDate = {};
    foreach OwmForecastItem item in items {
        string date = localDateTime(item.dt, offsetSeconds)[0];
        int pop = <int>((item.pop ?: 0.0) * 100.0).round();
        float wind = toKmh(item.wind.speed);
        string[] conds = conditionsByDate[date] ?: [];
        foreach OwmCondition c in item.weather {
            if conds.indexOf(c.description) is () {
                conds.push(c.description);
            }
        }
        conditionsByDate[date] = conds;
        DailyForecast? day = byDate[date];
        if day is () {
            if byDate.length() >= maxDays {
                break;
            }
            byDate[date] = {
                date,
                minC: round1(item.main.temp_min),
                maxC: round1(item.main.temp_max),
                conditions: "",
                precipitationChancePercent: pop,
                maxWindKmh: wind
            };
        } else {
            day.minC = float:min(day.minC, round1(item.main.temp_min));
            day.maxC = float:max(day.maxC, round1(item.main.temp_max));
            day.precipitationChancePercent = int:max(day.precipitationChancePercent, pop);
            day.maxWindKmh = float:max(day.maxWindKmh, wind);
        }
    }
    DailyForecast[] result = [];
    foreach [string, DailyForecast] [date, day] in byDate.entries() {
        day.conditions = string:'join(", ", ...(conditionsByDate[date] ?: []));
        result.push(day);
    }
    return result;
}

// Rejects empty or oversized input; OpenWeatherMap does the rest of the matching.
isolated function normalizeCity(string city) returns string|error {
    string q = city.trim();
    if q == "" {
        return error("Give a city name, such as \"Lisbon\" or \"Portland,US\"");
    }
    if q.length() > 100 {
        return error("Keep the city name under 100 characters");
    }
    return q;
}
