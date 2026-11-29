# Zoopaloola Reborn

Eine moderne, touchfreundliche Neuinterpretation des alten ICQ-Spiels **Zoopaloola** – ohne Originalgrafiken oder -sounds.

## Spielprinzip

- Zwei Teams mit je sechs Tierkugeln stehen auf einem Felsen mit sechs Ausgängen.
- Es gibt keinen neutralen Spielball: Jedes eigene Tier kann als Stoßkugel verwendet werden.
- Ein eigenes Tier antippen, entgegen der gewünschten Schussrichtung ziehen und loslassen.
- Nach jedem Stoß wechselt der Zug – unabhängig von Treffer, Fehlschuss oder Eigentor.
- Wer zuerst alle gegnerischen Tiere vom Felsen stößt, gewinnt.

Enthalten sind ein lokaler Zwei-Spieler-Modus und ein Einzelspieler-Modus gegen eine bewusst nicht perfekte KI.

## Builds

Jeder Push auf `main` und jeder manuell gestartete GitHub-Actions-Lauf erzeugt:

- `zoopaloola.apk` für direkte Android-Installation
- `zoopaloola.aab` für Google Play
- `zoopaloola-xcode.zip` mit dem vollständigen, unsignierten Xcode-Projekt

Die Dateien liegen anschließend im jeweiligen Workflow-Lauf unter **Artifacts**. Für eine App-Store-Veröffentlichung muss im Xcode-Projekt die Platzhalter-Team-ID `0000000000` durch das eigene Apple Developer Team ersetzt und das Projekt damit signiert werden. Für einen produktiven Play-Store-Release sollte in der CI ein eigener Android-Keystore hinterlegt werden; der Standard-Build ist installierbar, aber nicht für eine bestehende Store-App signiert.

## Lokal starten

1. Godot 4.3 öffnen.
2. `project.godot` importieren.
3. Projekt mit **F6/F5** starten.

## Herkunft der Mechanik

Die Umsetzung orientiert sich an zeitgenössischen Beschreibungen der ICQ-Fassung: Pool-ähnliches Spiel, sechs Tiere pro Seite, freie Wahl der eigenen Stoßkugel, sechs Ausgänge und Wechsel nach jedem Zug. Markenname, Figurenidee und historische Spielmechanik dienen ausschließlich als Referenz; alle Assets und der Code in diesem Repository sind neu erstellt.

