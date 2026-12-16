#!/bin/sh
# Weather for Waybar (custom/weather), from wttr.in. No API key needed.
#   weather.sh           print Waybar JSON (text, tooltip, class)
#   weather.sh refresh   just update the cache (used by nightshift.sh for sun times)
#
# Data is cached in ~/.cache/hyprforge/weather.json and refreshed at most every
# 15 minutes. If the network is down, the last good data is shown for up to 3 hours.

LOCATION=""   # "" = detect from your IP address. Or a city, e.g. "New York", or a ZIP code
UNITS="F"     # F or C

cache_dir="$HOME/.cache/hyprforge"
cache="$cache_dir/weather.json"
mkdir -p "$cache_dir"

age() { [ -f "$1" ] && echo $(( $(date +%s) - $(stat -c %Y "$1") )) || echo 999999; }

fetch() {
    loc=$(printf '%s' "$LOCATION" | sed 's/ /+/g')
    tmp="$cache.tmp"
    if curl -fsS --max-time 10 "https://wttr.in/${loc}?format=j1" -o "$tmp" \
        && jq -e '.current_condition[0]' "$tmp" > /dev/null 2>&1; then
        mv "$tmp" "$cache"
    else
        rm -f "$tmp"
    fi
}

[ "$(age "$cache")" -gt 900 ] && fetch
[ "$1" = "refresh" ] && exit 0

# Nothing usable: print an empty module, which Waybar hides
if [ ! -f "$cache" ] || [ "$(age "$cache")" -gt 10800 ]; then
    echo '{"text": "", "tooltip": "Weather unavailable", "class": "unavailable"}'
    exit 0
fi

# Day or night, from today's sunrise and sunset
now=$(date +%s)
rise=$(date -d "$(jq -r '.weather[0].astronomy[0].sunrise' "$cache")" +%s 2>/dev/null || echo 0)
set_=$(date -d "$(jq -r '.weather[0].astronomy[0].sunset' "$cache")" +%s 2>/dev/null || echo 0)
if [ "$now" -ge "$rise" ] && [ "$now" -lt "$set_" ]; then night=0; else night=1; fi

code=$(jq -r '.current_condition[0].weatherCode' "$cache")

# wttr.in / WorldWeatherOnline condition codes -> Nerd Font weather icons
case "$code" in
    113)                                         [ $night = 1 ] && icon="" || icon=""; cls=clear ;;
    116)                                         [ $night = 1 ] && icon="" || icon=""; cls=cloudy ;;
    119|122)                                     icon=""; cls=cloudy ;;
    143|248|260)                                 [ $night = 1 ] && icon="" || icon=""; cls=fog ;;
    176|263|266|293|296|353)                     [ $night = 1 ] && icon="" || icon=""; cls=rain ;;
    299|302|305|308|356|359)                     icon=""; cls=rain ;;
    179|182|185|281|284|311|314|317|350|362|365|374|377) icon=""; cls=snow ;;
    227|230|323|326|329|332|335|338|368|371|392|395)     icon=""; cls=snow ;;
    200|386|389)                                 icon=""; cls=storm ;;
    *)                                           icon=""; cls=cloudy ;;
esac

if [ "$UNITS" = "C" ]; then u=C; w=Kmph; wu="km/h"; else u=F; w=Miles; wu="mph"; fi

jq -c --arg icon "$icon" --arg u "$u" --arg w "$w" --arg wu "$wu" --arg cls "$cls" \
   --arg rise_i "" --arg set_i "" '
    .current_condition[0] as $c | .weather[0] as $d | .nearest_area[0] as $a |
    {
      text: "<span size=\"x-large\">\($icon)</span>  \($c["temp_" + $u])°",
      tooltip: (
        "<b>\($a.areaName[0].value // "Weather")</b>\n" +
        "\($c.weatherDesc[0].value)\n" +
        "\($c["temp_" + $u])°\($u), feels like \($c["FeelsLike" + $u])°\n" +
        "High \($d["maxtemp" + $u])°  Low \($d["mintemp" + $u])°\n" +
        "Humidity \($c.humidity)%  Wind \($c["windspeed" + $w]) \($wu)\n" +
        "\($rise_i) \($d.astronomy[0].sunrise)   \($set_i) \($d.astronomy[0].sunset)"
      ),
      class: $cls
    }' "$cache"
