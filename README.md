# Fedora Update Apps Scripts

[![Shell Script Checks](https://github.com/Obi-Wahn/fedora-update-apps-scripts/actions/workflows/shellcheck.yml/badge.svg)](https://github.com/Obi-Wahn/fedora-update-apps-scripts/actions/workflows/shellcheck.yml)

Eine Sammlung von Bash-Skripten, die Anwendungen unter Fedora Linux aktuell halten, deren Updates nicht (zeitnah) über die offiziellen Paketquellen (`dnf`) verfügbar sind. Jedes Skript prüft die neueste verfügbare Version (meist über die GitHub-API oder die offizielle Release-Seite), vergleicht sie mit der lokal installierten Version und installiert bei Bedarf automatisch das passende Paket (`.rpm` via `dnf`, bei GeneralsX, WorldBuilderX, Nextcloud Talk Desktop, Processing und Spotifast ein `.flatpak`-Bundle via `flatpak`).

## Enthaltene Updater

| Skript | Pakettyp | Aktualisiert |
| --- | --- | --- |
| `update_fastfetch.sh` | **RPM** | [Fastfetch](https://github.com/fastfetch-cli/fastfetch) über die GitHub-Releases |
| `update_docker_desktop.sh` | **RPM** | [Docker Desktop](https://www.docker.com/products/docker-desktop/) über die offiziellen Release Notes |
| `update_linwood_butterfly.sh` | **RPM** | [Linwood Butterfly](https://github.com/LinwoodDev/butterfly) über die GitHub-Releases |
| `update_linwood_flow.sh` | **RPM** | [Linwood Flow](https://github.com/LinwoodDev/Flow) über die GitHub-Releases |
| `update_moonfin.sh` | **RPM** | [Moonfin](https://github.com/Moonfin-Client/Moonfin-Core) über die GitHub-Releases |
| `update_OpenLogi.sh` | **RPM** | [OpenLogi](https://github.com/AprilNEA/OpenLogi) über die GitHub-Releases |
| `update_generalsx.sh` | **Flatpak** | [GeneralsX](https://github.com/fbraz3/GeneralsX) (nur Zero Hour) über die GitHub-Releases (siehe Hinweis unten) |
| `update_worldbuilderx.sh` | **Flatpak** | WorldBuilderX, der Karteneditor aus [GeneralsX](https://github.com/fbraz3/GeneralsX), über dieselben GitHub-Releases (siehe Hinweis unten) |
| `update_processing.sh` | **Flatpak** | [Processing 4](https://github.com/processing/processing4) (nur stabile Releases) über die GitHub-Releases (siehe Hinweis unten) |
| `update_spotifast.sh` | **Flatpak** | [Spotifast](https://spotifast.rocks) (nur stabile Releases) über die GitHub-Releases von [crmne/spotifast](https://github.com/crmne/spotifast) (siehe Hinweis unten) |
| `update_talk_desktop.sh` | **Flatpak** | [Nextcloud Talk Desktop](https://github.com/nextcloud/talk-desktop) (nur stabile Releases) über die GitHub-Releases von [nextcloud-releases/talk-desktop](https://github.com/nextcloud-releases/talk-desktop) (siehe Hinweis unten) |

**Pakettyp** sagt, in welcher Form das Programm installiert wird: **RPM** heißt `.rpm`-Paket über `dnf`, **Flatpak** heißt `.flatpak`-Bundle über `flatpak` (system-weit). Andere Formen wie AppImage, `tar.gz`-Archiv oder einzelne Binärdatei nutzt derzeit kein Skript. Jedes Skript nennt seinen Typ zusätzlich in der zweiten Zeile (`# Pakettyp: RPM` bzw. `# Pakettyp: Flatpak`); `update_all.sh` liest diese Zeile und zeigt den Typ beim Start jedes Updaters an, z.B. `🔄 Führe aus: processing (Flatpak)`. Fehlt die Zeile in einem neuen Skript, erscheint nur der Name.

Alle Skripte liegen direkt im Wurzelverzeichnis und binden [`common.sh`](./common.sh) ein, das gemeinsam genutzte Funktionen bereitstellt (siehe unten). `common.sh` ist kein eigenständiger Updater; die Datei wird nur per `source` eingebunden und muss nicht ausführbar sein oder manuell gestartet werden.

Für Moonfin liegt zusätzlich eine Einrichtungsanleitung bei: [`Anleitung_Moonfin_auf_Fedora_44_einrichten.md`](./Anleitung_Moonfin_auf_Fedora_44_einrichten.md).

### Sonderfall: Flatpak-basierte Updater (GeneralsX, WorldBuilderX, Nextcloud Talk Desktop, Processing, Spotifast)

GeneralsX (samt Karteneditor WorldBuilderX), Nextcloud Talk Desktop und Processing veröffentlichen für Linux keine `.rpm`-Pakete, sondern `.flatpak`-Bundle-Dateien (GeneralsX, WorldBuilderX und Nextcloud Talk Desktop aktuell nur für x86_64, Processing für x86_64 und aarch64). Spotifast bietet zwar auch ein RPM an, wird aber bewusst als Flatpak (x86_64 und aarch64) installiert. `update_generalsx.sh`, `update_worldbuilderx.sh`, `update_talk_desktop.sh`, `update_processing.sh` und `update_spotifast.sh` weichen deshalb vom gemeinsamen RPM-Muster ab. Alle fünf ermitteln nur noch Version und Download-URL (GeneralsX, WorldBuilderX und Talk per `find_github_latest_asset()`, Processing und Spotifast per eigener Abfrage, da deren Asset-Namen die Version enthalten) und überlassen den restlichen Ablauf der gemeinsamen Funktion `flatpak_update_app()` in `common.sh`:

* Installation/Update läuft über `sudo flatpak install --system --or-update`, nicht über `dnf`. Die Installation ist damit system-weit (`/var/lib/flatpak`) für alle Nutzer des Rechners verfügbar, genau wie eine Installation über GNOME Software, und nutzt wie `dnf` den `sudo`-Keepalive von `update_all.sh`. Ohne `sudo` verweigert polkit die Bundle-Installation je nach Sitzung mit „Flatpak system operation InstallBundle not allowed for user“. Damit flatpak unter `sudo` nicht fälschlich warnt, dass `/var/lib/flatpak/exports/share` nicht in `XDG_DATA_DIRS` enthalten ist (root hat eine stark reduzierte Umgebung), reicht das Skript das `XDG_DATA_DIRS` des Nutzers (bei Bedarf um diesen Pfad ergänzt) per `sudo env` an flatpak durch.
* Da die Bundle-Dateinamen keine Versionsnummer enthalten, merkt sich jedes Skript die zuletzt installierte Version zusätzlich in einer einfachen Marker-Datei (`.generalsxzh-installed-version`, `.worldbuilderx-installed-version`, `.talk-desktop-installed-version`, `.processing-installed-version` bzw. `.spotifast-installed-version`). Die Marker-Datei allein reicht aber nicht aus, um eine manuelle Deinstallation zu erkennen — deshalb fragt jedes Skript vor jedem Lauf zusätzlich per `flatpak_is_installed()` (`sudo flatpak info --system`) nach, ob die App tatsächlich noch installiert ist, und installiert bei Bedarf neu, selbst wenn der Marker bereits die aktuelle Version zeigt. Die Abfrage läuft bewusst schon mit `sudo`, da `flatpak info --system` ohne erhöhte Rechte auf manchen Systemen fälschlich "nicht gefunden" meldet.
* `flatpak_install_bundle()` fängt außerdem den Fall ab, dass `flatpak install` eine bereits exakt installierte Version als Fehler statt als No-Op behandelt (z.B. wenn zwar die App, aber noch keine Marker-Datei vorhanden ist). Als Erfolg gilt ein Fehler aber nur, wenn `flatpak info` danach genau die Zielversion meldet (Feld `Version`). Ist noch die alte oder keine Version erkennbar, meldet das Skript einen Fehlschlag und lässt die Marker-Datei unverändert.
* WorldBuilderX (App-ID `com.fbraz3.WorldBuilderX`, Asset `Linux-WorldBuilderX.flatpak`) erscheint in denselben Releases wie GeneralsX, hat aber ein eigenes Skript, damit es sich per `--skip worldbuilderx` getrennt ausschließen lässt.
* GeneralsX nutzt inzwischen Semver-Tags (z.B. `1.0.2`), früher aber freie Namen wie `GeneralsX-Beta-19`. Damit beide Formen funktionieren, greift dort (und bei WorldBuilderX) `validate_identifier()` (loser Format-Check) statt der strikten `validate_version()`. Nextcloud Talk Desktop nutzt normales Semver (`vX.Y.Z`, teils mit `-beta`-Suffix) und damit die strikte Validierung.
* `update_talk_desktop.sh` bezieht ausschließlich stabile Releases: Die Abfrage läuft gegen `/releases/latest`, was Vorabversionen mit `-beta`-Suffix als GitHub-Prerelease automatisch ausschließt.
* `update_processing.sh` fragt ebenfalls `/releases/latest` ab, Release Candidates (`-rc`) bleiben also außen vor. Die Tags haben die Form `processing-<Revision>-<Version>` (z.B. `processing-1434-4.5.6`); das Skript löst daraus die Version heraus und prüft sie mit `validate_version()`. Das Bundle wird lokal unter festem Namen (`processing-linux-x64.flatpak` bzw. `processing-linux-aarch64.flatpak`) abgelegt und installiert die App-ID `org.processing.pde`. Das ist nicht dieselbe App wie das Flathub-Paket `org.processing.processingide`; wer Processing bisher über Flathub installiert hat, hat danach beide Varianten parallel.
* `update_spotifast.sh` fragt ebenfalls `/releases/latest` ab, Betas (`vX.Y.Z-beta.N`, als GitHub-Prerelease markiert) bleiben außen vor. Die Tags haben die Form `vX.Y.Z`, das Skript entfernt das `v` und prüft die Version mit `validate_version()`. Gesucht wird das Asset `spotifast-<Tag>-x86_64.flatpak` bzw. `spotifast-<Tag>-aarch64.flatpak`; lokal liegt es unter festem Namen (`spotifast-x86_64.flatpak` bzw. `spotifast-aarch64.flatpak`) und installiert die App-ID `rocks.spotifast.Spotifast`. Das Bundle braucht die Freedesktop-Runtime 26.08, die flatpak bei der ersten Installation aus Flathub nachlädt (Flathub muss als Remote eingerichtet sein). Upstream installiert laut Download-Seite mit `--user`; das Skript installiert wie alle Flatpak-Updater system-weit. Eine vorhandene `--user`-Installation bleibt davon unberührt, beide Varianten liegen dann parallel.

## Gemeinsame Funktionsweise

Alle Skripte folgen demselben Muster; die wiederkehrenden Bausteine (Download, Prüfung, Versionsvergleich, Cleanup) liegen zentral in [`common.sh`](./common.sh), damit Verbesserungen an einer Stelle allen Skripten zugutekommen:

* **Architekturerkennung:** Ermittelt per `uname -m` automatisch, ob x86_64 oder aarch64 vorliegt, und wählt das passende `.rpm`-Paket.
* **Versionsabgleich mit Downgrade-Schutz:** Vergleicht die installierte Version (per `rpm -q` bzw. dem jeweiligen `--version`-Aufruf) mit der neuesten verfügbaren Version per `sort -V`. Ist die installierte Version bereits aktuell oder neuer, bricht das Skript ohne Download ab – ein versehentliches Downgrade wird so vermieden.
* **Robuste API-/Web-Abfrage:** Nutzt Python (`urllib`/`json`) für zuverlässiges JSON-Parsing der GitHub-API (inkl. Timeout und Fehlerursache auf stderr) bzw. `curl` mit Timeouts und Retry-Logik (`--retry`) für Downloads und Webseiten-Abfragen. Downloads brechen nicht nach einer festen Zeit ab, sondern erst, wenn 60 Sekunden lang kaum Daten ankommen (`--speed-limit`/`--speed-time`), damit auch große Pakete über langsamere Leitungen durchlaufen.
* **Validierung:** Prüft die extrahierte Versionsnummer per Regex, bevor sie in Dateinamen oder URLs verwendet wird.
* **Integritätsprüfung:** Verifiziert jedes heruntergeladene Paket vor der Installation mit `rpm -qip` (gültige RPM-Struktur) und `rpm -K` (Prüfsummen; eine ungültige GPG-Signatur führt zum Abbruch, ein fehlender Schlüssel oder ein unsigniertes Paket nur zu einem Hinweis).
* **Interrupt-sicheres Aufräumen:** Downloads landen zuerst in einer Zwischendatei (`*.part`) und werden erst bei Erfolg umbenannt. Ein `trap` entfernt die Zwischendatei, falls der Download per Strg+C abgebrochen wird; eine bereits vorhandene lokale Kopie bleibt dabei erhalten.
* **User-Space First:** Bei den RPM-Skripten laufen Download und Prüfung ohne Root-Rechte; `sudo` wird nur für den finalen `dnf install`-Schritt angefordert. Die Flatpak-Skripte brauchen `sudo` bereits für die Installationsprüfung (siehe Sonderfall oben).
* **Striktes Fehlermanagement:** Jedes Skript nutzt `set -Eeuo pipefail` und bricht bei Fehlern sauber mit einer verständlichen Meldung ab. Scheitert ein Befehl ohne eigene Fehlerbehandlung, meldet ein `ERR`-Trap Datei, Zeile, Befehl und Exit-Code.
* **Kein Start als root:** Die Skripte (und `update_all.sh`) verweigern den Start als root bzw. mit `sudo` – sie fordern `sudo` nur für die Installationsschritte selbst an. So gehören heruntergeladene Pakete und Marker-Dateien immer dem normalen Benutzer.
* **Dateiverwaltung mit lokaler Sicherung:** RPM-Pakete und Flatpak-Bundles werden in das jeweilige Skriptverzeichnis heruntergeladen (per `.gitignore` von Git ausgeschlossen). Für die aktuell installierte Version wird dort immer eine lokale Kopie vorgehalten – ist sie nicht vorhanden (z.B. nach einem frischen Klon), wird sie auch ohne anstehendes Update automatisch nachgeladen. Liegt das benötigte RPM bei einer Installation bereits als intakte lokale Kopie vor (z.B. nach einer Deinstallation), wird es nach der Prüfung wiederverwendet statt erneut heruntergeladen. Ältere RPM-Pakete desselben Programms werden dabei automatisch entfernt; die Flatpak-Bundles haben einen festen Dateinamen und werden bei einem Update einfach ersetzt.

## `update_all.sh` – alle Updates auf einmal

`update_all.sh` führt alle `update_*.sh`-Skripte im selben Verzeichnis nacheinander aus:

```bash
chmod +x update_all.sh
./update_all.sh
```

Dabei wird einmalig `sudo`-Zugriff angefordert und im Hintergrund wachgehalten, sodass die einzelnen Skripte nicht mehrfach nach dem Passwort fragen. Vor jedem Programm steht dessen Pakettyp in der Ausgabe (z.B. `🔄 Führe aus: fastfetch (RPM)`). Vor jeder Ausführung prüft `update_all.sh`, ob das jeweilige Skript dem aktuellen Nutzer gehört und ausführbar ist; andernfalls wird es übersprungen. Am Ende gibt es eine Zusammenfassung fehlgeschlagener Updates aus und beendet sich mit einem entsprechenden Exit-Code.

### Programme überspringen

Einzelne Programme lassen sich dauerhaft oder für einen Lauf ausschließen. Als Name gilt der Teil zwischen `update_` und `.sh` (z.B. `docker_desktop`, `linwood_flow`); Groß-/Kleinschreibung ist egal. `./update_all.sh --list` zeigt alle verfügbaren Namen.

> **Hinweis:** Linwood Butterfly und Linwood Flow hatten früher ein gemeinsames Skript (`update_linwood-apps.sh`). Steht in deiner Ausschlussliste noch `linwood-apps`, wird dieser Eintrag jetzt mit einer Warnung ignoriert; ersetze ihn durch `linwood_butterfly` und/oder `linwood_flow`.

**Dauerhaft per Ausschlussliste:** In `~/.config/fedora-update-apps/skip` (bzw. `$XDG_CONFIG_HOME/fedora-update-apps/skip`) steht ein Programmname pro Zeile, `#` leitet Kommentare ein. Die Datei liegt bewusst außerhalb des Repos und bleibt so bei einem `git pull` erhalten. Ein anderer Pfad lässt sich per `UPDATE_ALL_SKIP_FILE` angeben. Unbekannte Namen in der Datei führen nur zu einer Warnung.

```bash
mkdir -p ~/.config/fedora-update-apps
cat > ~/.config/fedora-update-apps/skip <<'EOF'
# Docker Desktop nutze ich auf diesem Rechner nicht
docker_desktop
EOF
```

**Für einen Lauf per Option:**

```bash
./update_all.sh --skip moonfin,generalsx   # zusätzlich zur Ausschlussliste überspringen
./update_all.sh --only fastfetch           # nur diese Programme, Ausschlussliste wird ignoriert
./update_all.sh --list                     # verfügbare Namen anzeigen
./update_all.sh --help
```

`--skip` und `--only` dürfen mehrfach angegeben und kombiniert werden (`--only a,b --skip b` führt nur `a` aus). Ein unbekannter Name auf der Kommandozeile bricht mit Exit-Code 2 ab, bevor `sudo` angefordert wird, damit Tippfehler auffallen. Übersprungene Programme werden im Lauf mit `⏭️` markiert und am Ende aufgelistet.

## Einzelne Skripte ausführen

Jedes Skript lässt sich auch unabhängig von `update_all.sh` starten:

```bash
chmod +x update_fastfetch.sh
./update_fastfetch.sh
```

## Systemvoraussetzungen

* **Betriebssystem:** Fedora Linux (oder kompatible RHEL-Derivate)
* **Architektur:** x86_64 oder aarch64
* **Abhängigkeiten:** `bash`, `curl`, `dnf`, `rpm`, `python3`, `coreutils` (u.a. `sort -V` für den Downgrade-Schutz) (je nach Skript zusätzlich `awk`, `grep`, `sed`; `update_generalsx.sh`, `update_worldbuilderx.sh`, `update_talk_desktop.sh`, `update_processing.sh` und `update_spotifast.sh` benötigen statt `dnf`/`rpm` zusätzlich `flatpak`; GeneralsX, WorldBuilderX und Talk sind aktuell nur für x86_64 verfügbar)

## Tests

Bei jedem Pull Request und jedem Push auf `main` laufen in GitHub Actions automatisch:

* **Syntax und ShellCheck** (`bash -n`, `shellcheck -x`) für alle Skripte.
* **Bats-Tests** (Ordner [`tests/`](./tests)) im aktuellen Fedora-Container:
  * `common.bats` – Hilfsfunktionen aus `common.sh` (Versionsvergleich, Downloads mit `.part`-Datei, Aufräumen, RPM-Prüfung, root-Sperre, ERR-Trap).
  * `scripts.bats` – Abläufe der Update-Skripte und von `update_all.sh` (Update, bereits aktuell, Fehlerfälle, Anzeige des Pakettyps). `dnf`, `rpm`, `curl`, `flatpak`, `sudo` und die GitHub-Abfragen werden dabei durch Attrappen aus [`tests/mocks/`](./tests/mocks) ersetzt; es wird nichts installiert oder heruntergeladen.
  * `rpm.bats` – `verify_rpm()` gegen das **echte** `rpm` der aktuellen Fedora-Version, mit Test-Paketen aus [`tests/build-test-rpms.sh`](./tests/build-test-rpms.sh) (unsigniert, gültig signiert, unbekannter Schlüssel, manipulierte Signatur, beschädigter Inhalt). So fallen Änderungen am Ausgabeformat von `rpm` sofort auf.

Lokal lassen sich die Tests mit installiertem `bats` als normaler Benutzer starten (`rpm.bats` wird ohne vorbereitete Test-Pakete übersprungen):

```bash
bats tests
```

## Hinweis zur Entwicklung (KI-Transparenz)

Der Quellcode dieser Skripte sowie Teile dieser Dokumentation wurden in Zusammenarbeit mit generativen KI-Modellen (Large Language Models) iterativ entwickelt, auf Robustheit geprüft und optimiert.

## Lizenz

Dieses Projekt ist Open Source und steht unter der [MIT-Lizenz](./LICENSE). Es kann frei verwendet, modifiziert und weitergegeben werden.
