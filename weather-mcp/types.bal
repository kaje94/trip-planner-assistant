// OpenWeatherMap responses (only the fields this server reads; the records are open, so other fields are ignored).

type OwmCondition record {
    string main;
    string description;
};

type OwmMain record {
    float temp;
    float feels_like;
    float temp_min;
    float temp_max;
    int humidity;
};

type OwmWind record {
    float speed;
};

type OwmSys record {
    string country?;
};

type OwmCurrent record {
    string name;
    int dt;
    int timezone;
    OwmMain main;
    OwmCondition[] weather;
    OwmWind wind;
    OwmSys sys;
};

type OwmForecastItem record {
    int dt;
    OwmMain main;
    OwmCondition[] weather;
    OwmWind wind;
    float pop?;
};

type OwmCity record {
    string name;
    string country?;
    int timezone;
};

type OwmForecast record {
    OwmForecastItem[] list;
    OwmCity city;
};

// What the tools return.

# The weather at a place right now.
public type CurrentWeather record {|
    # City and country, such as "Lisbon, PT"
    string location;
    # Local date and time at the location, such as "2026-12-09 14:30"
    string localTime;
    # Conditions, such as "light rain"
    string conditions;
    # Temperature in °C
    float temperatureC;
    # Feels-like temperature in °C
    float feelsLikeC;
    # Relative humidity in percent
    int humidityPercent;
    # Wind speed in km/h
    float windKmh;
|};

# One day of the forecast, in the location's local time.
public type DailyForecast record {|
    # Local date, such as "2026-12-10"
    string date;
    # Lowest temperature in °C
    float minC;
    # Highest temperature in °C
    float maxC;
    # Conditions seen during the day, such as "clear sky, light rain"
    string conditions;
    # Highest chance of precipitation during the day, in percent
    int precipitationChancePercent;
    # Strongest wind during the day, in km/h
    float maxWindKmh;
|};

# A daily forecast for a place.
public type Forecast record {|
    # City and country, such as "Lisbon, PT"
    string location;
    # One entry per local day, starting today
    DailyForecast[] days;
|};
