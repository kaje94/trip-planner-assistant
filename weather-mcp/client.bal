import ballerina/http;
import ballerina/log;
import ballerina/time;

// The OpenWeatherMap API key. A secret: set per environment on Choreo Cloud, never committed.
configurable string openWeatherApiKey = ?;

// OpenWeatherMap's address. Override only to point at a stub.
configurable string openWeatherUrl = "https://api.openweathermap.org";

final http:Client owm = check new (trimSlash(openWeatherUrl), timeout = 15);

isolated function fetchCurrent(string city) returns OwmCurrent|error {
    OwmCurrent|http:ClientError res =
        owm->/data/["2.5"]/weather(q = city, units = "metric", appid = openWeatherApiKey);
    return res is http:ClientError ? owmError(res, city) : res;
}

isolated function fetchForecast(string city) returns OwmForecast|error {
    OwmForecast|http:ClientError res =
        owm->/data/["2.5"]/forecast(q = city, units = "metric", appid = openWeatherApiKey);
    return res is http:ClientError ? owmError(res, city) : res;
}

// A 404 means the city is unknown; tell the caller so it can retry with another spelling. Other failures are logged
// without the request URL, which carries the API key.
isolated function owmError(http:ClientError err, string city) returns error {
    if err is http:ClientRequestError {
        int status = err.detail().statusCode;
        if status == 404 {
            return error(string `No city named "${city}" was found. Try "City,CC" with a two-letter country code, such as "Paris,FR".`);
        }
        if status == 401 {
            log:printError("OpenWeatherMap rejected the API key", statusCode = status);
            return error("The weather service is not configured correctly right now.");
        }
        if status == 429 {
            log:printWarn("OpenWeatherMap rate limit reached", statusCode = status);
            return error("The weather service is busy. Try again in a minute.");
        }
        log:printError("OpenWeatherMap rejected the request", statusCode = status);
        return error("The weather service rejected this request.");
    }
    log:printError("OpenWeatherMap call failed", 'error = err);
    return error("The weather service is unavailable right now.");
}

// "YYYY-MM-DD HH:MM" for a Unix time shifted by a UTC offset in seconds.
isolated function localDateTime(int unixSeconds, int offsetSeconds) returns [string, string] {
    time:Civil c = time:utcToCivil([unixSeconds + offsetSeconds, 0d]);
    string date = string `${c.year}-${pad(c.month)}-${pad(c.day)}`;
    return [date, string `${pad(c.hour)}:${pad(c.minute)}`];
}

isolated function pad(int n) returns string => n < 10 ? string `0${n}` : n.toString();

isolated function location(string name, string? country) returns string =>
    country is string && country != "" ? string `${name}, ${country}` : name;

isolated function toKmh(float metersPerSecond) returns float => round1(metersPerSecond * 3.6);

isolated function round1(float x) returns float => x.round(1);

isolated function trimSlash(string url) returns string {
    string u = url;
    while u.endsWith("/") {
        u = u.substring(0, u.length() - 1);
    }
    return u;
}
