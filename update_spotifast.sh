#!/bin/bash
# Pakettyp: Flatpak

# Striktes Fehlermanagement
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Spotifast (https://spotifast.rocks, Quellcode https://github.com/crmne/spotifast)
# veröffentlicht in seinen GitHub-Releases u.a. ein Flatpak-Bundle für x86_64 und
# aarch64 (App-ID rocks.spotifast.Spotifast). Die Tags haben die Form "vX.Y.Z"
# (Betas als "vX.Y.Z-beta.N" und GitHub-Prerelease), die Asset-Namen enthalten
# das Tag samt "v" (z.B. "spotifast-v0.19.0-x86_64.flatpak"). Bezogen werden nur
# stabile Releases über /releases/latest. Das Bundle benötigt die Freedesktop-
# Runtime 26.08, die flatpak bei der Installation aus Flathub nachlädt.

require_cmd curl "curl ist nicht installiert."
require_cmd python3 "python3 ist nicht installiert."
require_cmd flatpak "flatpak ist nicht installiert."

APP_ID="rocks.spotifast.Spotifast"
MARKER_FILE="$SCRIPT_DIR/.spotifast-installed-version"

echo "🔍 Suche nach der neuesten stabilen Spotifast-Version..."

DL_ARCH=$(detect_arch "x86_64" "aarch64") || exit 1

# Lokale Kopie mit festem Dateinamen (ohne Version), damit sie bei einem Update
# ersetzt wird und keine alten Bundles liegen bleiben (siehe flatpak_update_app)
TARGET_FILE="$SCRIPT_DIR/spotifast-${DL_ARCH}.flatpak"

if ! RELEASE_INFO=$(python3 -c '
import urllib.request, json, sys
try:
    req = urllib.request.urlopen("https://api.github.com/repos/crmne/spotifast/releases/latest", timeout=15)
    data = json.loads(req.read().decode())
    tag = data.get("tag_name", "")
    wanted = f"spotifast-{tag}-{sys.argv[1]}.flatpak"
    url = ""
    for asset in data.get("assets", []):
        if asset.get("name") == wanted:
            url = asset.get("browser_download_url", "")
            break
    if not tag or not url:
        print("Kein passendes Flatpak-Bundle in der neuesten Release gefunden", file=sys.stderr)
        sys.exit(1)
    print(f"{tag}|{url}")
except Exception as e:
    print(f"{type(e).__name__}: {e}", file=sys.stderr)
    sys.exit(1)
' "$DL_ARCH"); then
    echo "❌ Fehler: Konnte die neueste stabile Spotifast-Release nicht abrufen (siehe Ursache oben)." >&2
    exit 1
fi

TAG=$(echo "$RELEASE_INFO" | cut -d'|' -f1)
URL=$(echo "$RELEASE_INFO" | cut -d'|' -f2)

# "v"-Präfix entfernen ("v0.19.0" -> "0.19.0")
VERSION="${TAG#v}"
validate_version "$VERSION" || exit 1

flatpak_update_app "Spotifast" "$APP_ID" "$TARGET_FILE" "$MARKER_FILE" "$VERSION" "$URL" || exit 1
