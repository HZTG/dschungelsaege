# Dschungelsäge

Multiplayer-Holzfällerspiel (Godot 4.4.1). Der Host-PC ist der Server (UDP-Port 7777, Spielsuche im Netzwerk über 7778).

## Neue Version veröffentlichen (Auto-Update)
1. `VERSION` in `main.gd` erhöhen.
2. `godot --headless --export-pack "Windows" update/game.pck`
3. In `update/version.json` die neue Versionsnummer eintragen, committen, pushen.

Das Spiel prüft beim Start `update/version.json`, lädt `game.pck` und startet neu.
Für eine neue `.exe` zusätzlich `BUILD_VERSION` in `boot.gd` anheben.
