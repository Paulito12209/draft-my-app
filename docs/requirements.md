# Requirements: Draft My App, Mockup-Tool als Claude-Artefakt

Name: **Draft My App**

Stand: 27.12.2026 · Entwurf · Es ist noch nichts gebaut.
Mit **(Vorschlag)** markierte Punkte wurden im Gespräch nicht besprochen und brauchen dein Okay.

## 1. Zweck

- **Ziel:** Schnell Handy-Mockups für eigene App-Ideen bauen, ohne zu coden.
- **Zielgruppe:** Menschen ohne Technik-Hintergrund, die eine eigene App planen.
- **Form:** Ein Claude-Artefakt, kostenlos und öffentlich per Link nutzbar.
- **Leitidee:** Aufbau wie Notion, Fläche wie Figma. Man muss sich nur eine Taste merken: `/`.

**Fertig ist der Prototyp, wenn** jemand ohne Erklärung einen Handy-Rahmen einfügt, ihn füllt, Text und Farbe ändert, die Vorschau öffnet und das Ergebnis exportiert, am Desktop und am Handy.

## 2. Wichtigste Einschränkung

**Wer das Artefakt nur über den öffentlichen Link öffnet, kann keine Dateien herunterladen.** Anthropic sperrt das für Personen außerhalb deiner Organisation ([Quelle](https://code.claude.com/docs/en/artifacts.md)). HTML-Datei, ZIP, Bilder und Projektdatei funktionieren also bei dir, aber nicht bei öffentlichen Besuchern.

| Funktion | Du (angemeldet) | Öffentlicher Link |
|---|---|---|
| Öffnen, bauen, Vorschau | ja | ja, ohne Claude-Konto |
| Speichern im eigenen Browser | ja | ja, soweit der Browser es zulässt |
| Projektdatei importieren | ja | ja |
| Für Figma kopieren, HTML-Code kopieren | ja | ja, noch zu testen |
| HTML, ZIP, Bild, Projektdatei herunterladen | ja | **nein** |
| Speichern in Claudes Artefakt-Datenbank | ja | **nein**, nur lesen nach Anmeldung |

**Entschieden:** Besucher bekommen statt eines toten Download-Buttons „Code kopieren“ und „Für Figma kopieren“. Das gilt, solange es noch keine native App gibt. Dort sind Downloads für alle vorgesehen.

## 3. Design

- Sehr minimalistisch, dunkel und ruhig. Referenz ist die Desktop-App Antigravity, nur für den Look.
- Kaum Rahmenlinien. Bereiche trennen sich über Farbabstufungen, der Fokus liegt auf dem Canvas.
- Kein typischer KI-Look, keine unnötigen Erklärtexte.
- Beim Bauen den Skill „Frontend Design“ von Anthropic verwenden.
- Das Artefakt erkennt selbst, ob es am Desktop oder am Handy läuft.

## 4. Desktop

**Sidebar links**
- Pages, Ordner und Gruppenabschnitte. Ordner können in Abschnitten liegen.
- Bereich „Angepinnt“ oben.
- Kein Chat.

**Canvas rechts**
- Eine Page kann mehrere Screens enthalten. Sie sind frei verschiebbar, ohne Pfeile dazwischen.
- `/` öffnet Vorschläge: zuerst iPhone-Rahmen, dann Android-Rahmen, danach Text, Formen und Bilder.
- `Enter` fügt den gewählten Rahmen in echten Maßen ein.
- Beim Hovern über einen Rahmen erscheint oben die Wahl **Leer** oder **Gefüllt**.
- Eine Werkzeugleiste enthält den farblich abgesetzten Play-Button für die Vorschau.

**„Gefüllt“ enthält**
1. Header: Logo links, Burgermenü rechts
2. H1-Titel
3. Card
4. Untere Navigation mit 4 Buttons

**Startauswahl der Rahmen (Vorschlag, vor dem Bauen gegenprüfen)**

| Gerät | Maße in Punkten |
|---|---|
| iPhone 18 Pro / 17 | 402 × 874 |
| iPhone 18 Pro Max | 440 × 956 |
| iPhone 17e | 390 × 844 |
| Pixel 10 | 412 × 923 |
| Galaxy S25 | 360 × 780 |

Quellen: [iPhone](https://screensizechecker.com/devices/iphone-viewport-sizes), [Android](https://screensizechecker.com/devices/android-viewport-sizes)

## 5. Handy

- **Start:** Die Sidebar ist die Startansicht. Eine Page öffnet sich im Vollbild.
- **Canvas:** Zoomen und Verschieben mit zwei Fingern.
- **Oben links:** immer der Menü-Button (zwei Striche), zurück zur Sidebar.
- **Oben:** Titel, Teilen, Drei-Punkte-Menü.
- **Unten:** schwebende, abgerundete Leiste mit Plus, Text, Formen, Bilder und Play. Plus öffnet dieselben Vorschläge wie `/`.
- **Bei Text:** Die Leiste wandert über die Tastatur und zeigt rechts abgetrennt einen Button zum Ausblenden.
- **Leer/Gefüllt:** erscheint beim Antippen des Rahmens, weil es am Handy kein Hovern gibt **(Vorschlag)**.

## 6. Page-Kopf (Desktop und Handy)

- **Titel:** Standard ist „Ohne Titel“ in Grau. Antippen macht ihn bearbeitbar.
- **Teilen:** öffnet den Export (Abschnitt 9).
- **Drei Punkte:** Anpinnen, In Ordner verschieben, Duplizieren, Umbenennen, Löschen.

## 7. Vorschau und Bearbeiten

**Vorschau**
- Play zeigt den Screen im Vollbild wie eine echte App.
- Beim ersten Mal erscheint ein kurzer Hinweis: „Vorschau-Modus. Zum Beenden auf den Bildschirm tippen.“
- Tippen zeigt oben links den Schließen-Button.

**Bearbeiten aus der Vorschau**
1. Komponente gedrückt halten, eine Stift-Option erscheint.
2. Stift antippen, der Bearbeiten-Modus startet.
3. Unten erscheint eine Leiste mit den passenden Optionen.
4. Oben stehen **Speichern** und **Zurücksetzen**.
5. Nach dem Speichern geht es automatisch zurück in die Vorschau.

| Element | Optionen |
|---|---|
| Fläche, Card, Button | Hintergrundfarbe, Eckenradius |
| Text | Textfarbe, Inhalt **(Vorschlag)** |
| Bild | Austauschen, Eckenradius **(Vorschlag)** |

## 8. Onboarding

- Kurze Einführung beim ersten Start mit möglichst wenig Text.
- **Vorschlag:** Statt einer Tour liegt eine Beispiel-Page bereit, mit genau einem Hinweis: „Tippe `/`“, am Handy „Tippe +“.

## 9. Export

| Ziel | Format | Hinweis |
|---|---|---|
| Code, einfach | eine `index.html` | alles in einer Datei |
| Code, Projekt | ZIP | `index.html`, CSS, JS und Bilder getrennt |
| Bild | **PNG** (Standard), JPEG, WebP | PNG ist scharf bei Text, WebP meist am kleinsten |
| Figma | SVG in der Zwischenablage | danach in Figma `Cmd+V` |
| Sicherung | Projektdatei | wieder importierbar |

**Ein Screen oder alle**
- Standard ist der ausgewählte Screen. „Alle“ exportiert die ganze Page auf einmal.
- So soll „Alle“ funktionieren **(Vorschlag)**:

| Ziel | Ergebnis bei „Alle“ | Risiko |
|---|---|---|
| Bild | ZIP mit einem Bild pro Screen | gering |
| `index.html` | eine Seite, alle Screens nebeneinander | gering |
| ZIP-Projekt | eine HTML-Datei pro Screen, gemeinsames CSS | gering |
| Figma | ein SVG, jeder Screen als eigene Gruppe nebeneinander | mittel: viele Screens oder große Fotos machen es schwer |

- Figma mit 1, 5 und 20 Screens testen. Wird es zu groß, weist die App darauf hin und empfiehlt den Einzelexport.

**Figma im Detail**
- Nach „Für Figma kopieren“ bestätigt ein Fenster den Erfolg und nennt den nächsten Schritt.
- Ergebnis sind bearbeitbare Vektoren und Textebenen, keine Auto-Layouts und keine Komponenten.
- **Muss früh getestet werden:** ob das Einfügen klappt und Text als Text ankommt. Nutzer berichten, dass Text aus anderen Tools in Figma als [einzelne Buchstabenformen](https://forum.figma.com/suggest-a-feature-11/problem-with-svg-import-text-converted-to-individual-vector-letters-instead-of-editable-text-frames-42820) landete.

## 10. Speicherung

- Alles wird automatisch lokal im Browser gespeichert. Das übersteht auch neue Versionen des Artefakts.
- **Keine Synchronisierung:** Handy und Mac haben getrennte Daten. Der Umzug geht nur über die Projektdatei.
- **Risiko:** Browser dürfen lokale Daten löschen, etwa bei Speichermangel oder [längerer Nichtnutzung](https://webkit.org/?p=14403). Die App soll deshalb ab und zu dezent an eine Sicherung erinnern **(Vorschlag)**.
- Lässt der Browser kein Speichern zu, sagt die App das deutlich **(Vorschlag)**.

**Später**
- Ordner auf dem Rechner wählen. Im Browser geht das nur in Chrome und Edge und im Artefakt voraussichtlich gar nicht.
- Dafür gibt es zwei Wege: eine eigene Desktop-App (z. B. Tauri) oder das Artefakt über die Claude-Desktop-App installieren. Installierte Artefakte können auf Dateien zugreifen. Ob das auch für öffentliche Nutzer geht, ist ungeprüft.
- Cloud-Speicherung.

## 11. Öffentlich teilen

- Neue Artefakte sind privat. Den öffentlichen Link schaltest du selbst über „Teilen“ frei.
- Besucher sehen deine Pages nicht. Jeder arbeitet nur mit seinen eigenen Daten im eigenen Browser.
- Das Tool ruft Claude nicht auf und verbraucht beim Benutzen kein Claude-Kontingent, weder deins noch das der Besucher.
- Server von außen sind gesperrt. Eine eigene Cloud wie Supabase lässt sich im Artefakt daher nicht direkt anbinden.

## 12. Offene Fragen und Logiklücken

**Entschieden am 27.12.2026**
- Öffentliche Besucher kopieren, statt herunterzuladen, bis es die native App gibt.
- Die App wird neu gebaut.
- Eine Page kann mehrere frei verschiebbare Screens haben.
- Export pro Screen, mit der Option „Alle“.

**Lücken mit Lösungsvorschlag**

| Lücke | Vorschlag |
|---|---|
| Bearbeiten wurde nur aus der Vorschau beschrieben, nicht direkt im Canvas | Element im Canvas anklicken öffnet dieselbe Leiste |
| Nach dem Speichern geht es immer in die Vorschau, auch wenn man aus dem Canvas kam | Zurück dorthin, wo man gestartet ist |
| Man verlässt das Bearbeiten, ohne zu speichern | Kurz nachfragen: Speichern oder Verwerfen |
| „Gedrückt halten“ ist am Desktop ungewohnt | Dort zusätzlich Rechtsklick |
| Wechsel von „Gefüllt“ zu „Leer“ löscht eigene Änderungen | Rückgängig anbieten |
| Kein Rückgängig besprochen | `Cmd+Z` am Desktop, Button am Handy |
| Löschen ist endgültig | Papierkorb oder kurzes „Rückgängig“ |
| Welchen Screen zeigt Play bei mehreren? | Den ausgewählten, sonst den ersten |
| Vorschau-Gerät und Rahmen sind verschieden groß | Am Handy auf die Breite einpassen, am Desktop in Originalgröße mittig |
| „Vollbild“ am Handy | Leisten von Browser oder Claude bleiben eventuell sichtbar, auf dem iPhone testen |
| „Teilen“ in der App (Export) und „Teilen“ von Claude (Link) heißen gleich | In der App „Exportieren“ nennen |

## 13. Nicht im Umfang

- Abläufe, Pfeile oder Klickpfade zwischen Screens
- Chat oder KI-Erzeugung von Layouts
- Konten, Cloud, Synchronisierung und gemeinsames Bearbeiten
- Ordner-Zugriff und native App (kommt später)
- Auto-Layouts und Komponenten in Figma
- Fertige, funktionierende Apps: Der Code-Export ist ein Mockup
