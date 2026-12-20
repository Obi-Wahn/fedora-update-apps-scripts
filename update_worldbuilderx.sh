#!/bin/bash
# Pakettyp: Flatpak

# Striktes Fehlermanagement
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# WorldBuilderX ist der Karteneditor aus dem GeneralsX-Projekt
# (https://github.com/fbraz3/GeneralsX). Er wird in denselben Releases wie
# GeneralsX als eigenes Flatpak-Bundle (App-ID com.fbraz3.WorldBuilderX)
# veröffentlicht, ein RPM gibt es nicht. Ablauf wie in update_generalsx.sh.

require_cmd curl "curl ist nicht installiert."
require_cmd python3 "python3 ist nicht installiert."
require_cmd flatpak "flatpak ist nicht installiert."

APP_ID="com.fbraz3.WorldBuilderX"
ASSET_NAME="Linux-WorldBuilderX.flatpak"
MARKER_FILE="$SCRIPT_DIR/.worldbuilderx-installed-version"
TARGET_FILE="$SCRIPT_DIR/$ASSET_NAME"

echo "🔍 Suche nach der neuesten WorldBuilderX-Version..."

# Das veröffentlichte Flatpak-Bundle wird aktuell nur für x86_64 gebaut
ARCH="$(uname -m)"
if [ "$ARCH" != "x86_64" ]; then
    echo "❌ Fehler: Architektur $ARCH wird von WorldBuilderX (aktuell nur x86_64-Flatpaks) nicht unterstützt." >&2
    exit 1
fi

if ! RELEASE_INFO=$(find_github_latest_asset "fbraz3/GeneralsX" "$ASSET_NAME"); then
    echo "❌ Fehler: Konnte die neueste WorldBuilderX-Release nicht abrufen (siehe Ursache oben)." >&2
    exit 1
fi

TAG=$(echo "$RELEASE_INFO" | cut -d'|' -f1)
URL=$(echo "$RELEASE_INFO" | cut -d'|' -f2)

# Gleiche Tags wie GeneralsX (Semver wie "1.5.1"), daher derselbe lose Format-Check.
validate_identifier "$TAG" || exit 1

flatpak_update_app "WorldBuilderX" "$APP_ID" "$TARGET_FILE" "$MARKER_FILE" "$TAG" "$URL" || exit 1
