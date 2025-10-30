#!/usr/bin/env bash
# <swiftbar.title>Bandwidth Meter (RX/TX)</swiftbar.title>
# <swiftbar.version>1.0</swiftbar.version>
# <swiftbar.author>Henry_PFeifer</swiftbar.author>
# <swiftbar.author.github>hnrp2fr</swiftbar.author.github>
# <swiftbar.desc>shows network traffic, with additional symbols, Idle → „−−“, KB/s → „−▼/−▲“, MB/s → „▼▼/▲▲“</swiftbar.desc>
# <swiftbar.image>network</swiftbar.image>
# <swiftbar.dependencies>ifstat</swiftbar.dependencies>
# <swiftbar.abouturl>https://github.com/hnrp2fr/swiftbar-bandwidth</swiftbar.abouturl>

# brew install ifstat

# SwiftBar: bandwidth with symbols, Idle „−−“, KB/s „−▼/−▲“, MB/s „▼▼/▲▲“

# --- Einstellungen ---
IFACE="en??"      # aktives Interface
VALUE_WIDTH=8     # Breite für "999 KB/s" bzw. "999 MB/s" (8 Zeichen)

# Suchpfade (Apple Silicon + Standard)
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:${PATH}"

# ifstat prüfen
if ! command -v ifstat >/dev/null 2>&1; then
  echo "ifstat missing"
  echo "---"
  echo "please install 'ifstat' (f.e. via Homebrew: brew install ifstat)"
  exit 0
fi

# --- Wert formatieren (KB/s -> MB/s), ganzzahlig, feste Breite ---
format_value_int() {
  # $1: v in KB/s
  local v="$1" out
  if (( $(echo "$v >= 1000" | bc -l) )); then
    # MB/s ganzzahlig
    local mb="$(printf "%.0f" "$(echo "$v/1000" | bc -l)")"
    out="${mb} MB/s"
  else
    # KB/s ganzzahlig
    local kb="$(printf "%.0f" "$v")"
    out="${kb} KB/s"
  fi
  printf "%${VALUE_WIDTH}s" "$out"
}

# --- Pfeil-Logik: RX = unten ▼, TX = oben ▲ ---
# Idle (< 1 KB/s): "−−"
# KB/s:            "−▼" bzw. "−▲"
# MB/s:            "▼▼" bzw. "▲▲"
arrow_field_rx() {
  local v="$1"; local MINUS="−"
  if (( $(echo "$v < 1" | bc -l) )); then
    printf "%s%s" "$MINUS" "$MINUS"
  elif (( $(echo "$v >= 1000" | bc -l) )); then
    printf "▼▼"
  else
    printf "%s▼" "$MINUS"
  fi
}
arrow_field_tx() {
  local v="$1"; local MINUS="−"
  if (( $(echo "$v < 1" | bc -l) )); then
    printf "%s%s" "$MINUS" "$MINUS"
  elif (( $(echo "$v >= 1000" | bc -l) )); then
    printf "▲▲"
  else
    printf "%s▲" "$MINUS"
  fi
}

# Alle Interfaces
INTERFACES=$(ifconfig -lu)

# Messung (0.1s, 1 Sample)
HEAD=$(ifstat -n -w -i "$IFACE" 0.1 1 2>/dev/null | tail -n 1)
if [[ -z "$HEAD" ]]; then
  RX="0"; TX="0"
else
  RX=$(echo "$HEAD" | awk '{print $1}')
  TX=$(echo "$HEAD" | awk '{print $2}')
fi

# Titelzeile (feste Spalten, ruhige Pfeile)
echo "$(arrow_field_rx "$RX") $(format_value_int "$RX")    $(arrow_field_tx "$TX") $(format_value_int "$TX")    [${IFACE}]"
echo "---"

# Dropdown: andere Interfaces im selben Stil
for I in ${INTERFACES}; do
  if [[ "$I" != "$IFACE" ]]; then
    LINE=$(ifstat -n -w -i "$I" 0.1 1 2>/dev/null | tail -n 1)
    if [[ -z "$LINE" ]]; then
      RXI="0"; TXI="0"
    else
      RXI=$(echo "$LINE" | awk '{print $1}')
      TXI=$(echo "$LINE" | awk '{print $2}')
    fi
    echo "$I:  $(arrow_field_rx "$RXI") $(format_value_int "$RXI")    $(arrow_field_tx "$TXI") $(format_value_int "$TXI")"
  fi
done
