#!/bin/sh

TORRC=${TORRC:-/etc/tor/torrc}
SERVICES=${SERVICES:-/var/lib/tor/hidden_service}
EVERY=${EVERY:-30}

# Tor doesn't start when one of these is open to others
find "$SERVICES" -type d -exec chmod 0700 {} +

# addresses of the webservers in torrc, fails while one of them can't be found
addresses() {
  for host in $(sed -n 's/^[[:space:]]*HiddenServicePort[[:space:]][[:space:]]*[0-9][0-9]*[[:space:]][[:space:]]*\([^:/[:space:]]*\):[0-9]*[[:space:]]*$/\1/p' "$TORRC" | sort -u); do
    ip=$(getent hosts "$host") || return 1
    echo "$ip" | awk '{print $1}'
  done
}

# Tor gives up when the webserver isn't there yet
until now=$(addresses); do
  echo "Waiting for the webserver from $TORRC"
  sleep 3
done

tor -f "$TORRC" &
TOR=$!
trap 'kill -TERM $TOR' TERM INT

# Tor looks the name up only once, a webserver that was made again has another address
while sleep "$EVERY"; do
  if new=$(addresses) && [ "$new" != "$now" ]; then
    echo "The webserver has a new address, reloading Tor"
    now=$new
    kill -HUP $TOR
  fi
done &
WATCH=$!

# the container stops together with Tor, so its restart policy works
wait $TOR
CODE=$?
kill -0 $TOR 2>/dev/null && { wait $TOR; CODE=$?; }
kill $WATCH 2>/dev/null
exit $CODE
