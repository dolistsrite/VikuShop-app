# Vikunja DL: eigenes Logo (Fork)

Ein Fork, der eigene Builds verteilt, braucht eigenen Namen und eigenes Logo
(`branding/README.md`, „Name and logo“). Vikunja DL nutzt ein orangenes
Katzengesicht im Emoji-Stil auf Vikunja-Blau `#196AFF`.

- `cat.svg`: einzige Quelle (eigene Zeichnung). Gruppen `#cat` (farbig),
  `#silhouette` und `#cutouts` (einfarbiges Symbol).
- `build-fork-icons.py`: rendert alle eingecheckten App-Icons (Android-Launcher,
  adaptive Ebenen, Monochrom, Statusleiste, iOS hell/dunkel/getönt, In-App-Logo)
  in der Größe und dem PNG-Farbtyp, den die Datei schon hat. Braucht
  `rsvg-convert` (librsvg2-bin) und ImageMagick 7. Kein Flutter nötig.
- `preview.png`: iOS-Icon, In-App-Logo, adaptiver Vordergrund, Statusleiste.

Upstreams `branding/source/logo.svg` und `branding/png/` bleiben unverändert,
damit `app/test/app/app_icons_test.dart` (Hash, Blau, Weiß) weiter gilt.

```sh
python3 -I branding/fork/build-fork-icons.py
```
