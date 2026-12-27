import AppKit
import DraftKit
import SwiftUI

/*
 * ANPASSBARE WERTE IN DIESER DATEI
 * Pfad: apps/macos/DraftMyApp/Theme.swift
 * -----------------------------------
 * Hier änderst du das Aussehen der ganzen Mac-App.
 *
 * canvas      -> Hintergrund der Zeichenfläche (dunkelster Ton)
 * dots        -> feine Punkte auf der Zeichenfläche
 * sidebar     -> Hintergrund der Seitenleiste
 * raised      -> Menüs, Werkzeugleiste, Fenster
 * active      -> Zeile unter der Maus oder ausgewählte Seite
 * text        -> normaler Text
 * quiet       -> unwichtiger Text und Symbole
 * play        -> Play-Knopf und "Speichern"
 * onPlay      -> Symbol und Text auf dem Play-Knopf
 * selection   -> Umrandung um ausgewählte Elemente
 * sidebarWidth -> Breite der Seitenleiste
 * row         -> Höhe einer Zeile in der Seitenleiste
 * small / normal -> Schriftgrößen der Oberfläche
 *
 * Farben und Texte der eingefügten Handy-Screens stehen in
 * packages/DraftKit/Sources/DraftKit/Templates.swift
 */
enum Theme {
    static let canvas = Color(hex: "#141B1C")
    static let dots = Color(hex: "#263334")
    static let sidebar = Color(hex: "#1B2425")
    static let raised = Color(hex: "#273334")
    static let active = Color(hex: "#324142")
    static let text = Color(hex: "#E7EDEC")
    static let quiet = Color(hex: "#96A6A5")
    static let play = Color(hex: "#F0B072")
    static let onPlay = Color(hex: "#2A1A08")
    static let selection = Color(hex: "#6FC3D6")

    static let sidebarWidth: CGFloat = 244
    static let row: CGFloat = 30
    static let small: CGFloat = 12
    static let normal: CGFloat = 13.5

    /// Farben, die beim Bearbeiten zur Auswahl stehen
    static let swatches = ["#FFFFFF", "#EEF2F1", "#C9D3D1", "#6C7B7A", "#14201F", "#000000",
                           "#1F6F78", "#2F6FDE", "#6C4FD3", "#C93F6B", "#D9542B", "#E9A93A",
                           "#3E8E5A", "#CFE7E4", "#DCE6FB", "#E6DFFA", "#FADDE6", "#FBE9CF"]
}

extension Color {
    init(hex: String) { self.init(cgColor: Hex.cgColor(hex)) }
}

/// Symbolknopf, der beim Überfahren heller wird
struct IconButton: View {
    let symbol: String
    let label: String
    var size: CGFloat = 30
    var isOn = false
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .medium))
                .foregroundStyle(hover || isOn ? Theme.text : Theme.quiet)
                .frame(width: size, height: size)
                .background(hover || isOn ? Theme.active : .clear, in: RoundedRectangle(cornerRadius: size * 0.27))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}

/// Textknopf. `strong` ist die eine wichtige Aktion.
struct QuietButton: ButtonStyle {
    var strong = false
    @State private var hover = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: Theme.normal, weight: strong ? .semibold : .medium))
            .foregroundStyle(strong ? Theme.onPlay : Theme.text)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(strong ? Theme.play : (hover ? Theme.active : .clear), in: RoundedRectangle(cornerRadius: 9))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Rectangle())
            .onHover { hover = $0 }
    }
}

extension View {
    /// Schwebende Fläche für Leisten und Menüs
    func floating(_ radius: CGFloat = 14) -> some View {
        background(Theme.raised, in: RoundedRectangle(cornerRadius: radius))
            .shadow(color: .black.opacity(0.4), radius: 16, y: 7)
    }
}
