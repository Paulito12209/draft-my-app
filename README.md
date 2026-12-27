# Draft My App

Handy-Mockups für eigene App-Ideen bauen, ohne zu coden.

Pages und Ordner wie in Notion, daneben eine freie Fläche. `/` tippen, iPhone- oder Android-Rahmen einfügen, füllen, als Vorschau ansehen, exportieren.

**Status:** Prototyp für macOS. Was geplant ist, steht in den [Requirements](docs/requirements.md).

## Ein Repo, mehrere native Apps

Jede App ist nativ in der Sprache ihrer Plattform geschrieben. Es gibt keinen Cross-Plattform-Code.

| Ordner | Inhalt | Sprache | Stand |
|---|---|---|---|
| `apps/macos` | Mac-App | Swift, SwiftUI und AppKit | Prototyp |
| `apps/ios` | iPhone-App | Swift, SwiftUI | kommt später |
| `apps/android` | Android-App | Kotlin | kommt später |
| `apps/windows` | Windows-App | C# | kommt später |
| `packages/DraftKit` | Kern für macOS und iOS: Datenmodell, Vorlagen, Zeichnen, Export | Swift | Prototyp |

## Mac-App starten

Voraussetzung: macOS 14 oder neuer und Xcode 16 oder neuer.

1. `apps/macos/DraftMyApp.xcodeproj` in Xcode öffnen.
2. Oben auf den Play-Knopf klicken.

Ohne Xcode: Unter [Actions](https://github.com/Paulito12209/draft-my-app/actions) liegt bei jedem erfolgreichen Lauf die fertige App. Sie ist nicht von Apple beglaubigt. Beim ersten Öffnen musst du sie deshalb unter „Systemeinstellungen > Datenschutz & Sicherheit“ erlauben.

## Aussehen anpassen

| Was | Datei |
|---|---|
| Farben und Größen der Mac-App | `apps/macos/DraftMyApp/Theme.swift` |
| Farben und Texte der eingefügten Screens | `packages/DraftKit/Sources/DraftKit/Templates.swift` |
| Handy-Modelle und ihre Maße | `packages/DraftKit/Sources/DraftKit/Devices.swift` |
| Symbole | `packages/DraftKit/Sources/DraftKit/Icons.swift` |

## Lizenz

[MIT](LICENSE). Die mitgelieferte Schrift Inter steht unter der [SIL Open Font License](packages/DraftKit/Sources/DraftKit/Resources/Inter-LICENSE.txt).
