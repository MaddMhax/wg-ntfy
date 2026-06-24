#!/bin/bash
WG_INTERFACE="${WG_INTERFACE:-wg0}"
NTFY_URL="${NTFY_URL:?NTFY_URL manquant}"
NTFY_USER="${NTFY_USER:-}"
NTFY_PASS="${NTFY_PASS:-}"
THRESHOLD="${THRESHOLD:-180}"
POLL_INTERVAL="${POLL_INTERVAL:-30}"
VPS_NAME="${VPS_NAME:-$(hostname)}"

NTFY_AUTH=()
[ -n "$NTFY_USER" ] && NTFY_AUTH=(-u "${NTFY_USER}:${NTFY_PASS}")

declare -A active

notify() {  # $1 = message, $2 = tag
  curl -s "${NTFY_AUTH[@]}" -H "Title: WireGuard - ${VPS_NAME}" -H "Tags: $2" \
       -d "$1" "$NTFY_URL" >/dev/null
}

while true; do
  now=$(date +%s)
  while IFS=$'\t' read -r peer psk endpoint allowed ts rx tx keep; do
    [ -z "$peer" ] && continue
    if [ "$ts" -ne 0 ] && [ $((now - ts)) -le "$THRESHOLD" ]; then
      # peer actif
      if [ "${active[$peer]}" != "1" ]; then
        src="${endpoint%:*}"
        src="${src#[}"; src="${src%]}"
        notify "Connexion depuis ${src} sur ${VPS_NAME}" "lock"
        active[$peer]=1
      fi
    else
      # peer inactif
      if [ "${active[$peer]}" = "1" ]; then       # n'était actif qu'avant -> vraie déco
        notify "Déconnexion du peer ${allowed} sur ${VPS_NAME}" "unlock"
      fi
      active[$peer]=0
    fi
  done < <(wg show "$WG_INTERFACE" dump | tail -n +2)
  sleep "$POLL_INTERVAL"
done
