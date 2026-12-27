import AppKit
import DraftKit
import SwiftUI

/// Optionen für das ausgewählte Element. Zeigt nur, was zu ihm passt.
struct PropertyBar: View {
    @EnvironmentObject var model: AppModel
    var inPreview = false

    var body: some View {
        HStack(spacing: 4) {
            if let e = model.selectedElement {
                ColorButton(hex: e.color, label: e.kind == .text || e.kind == .icon ? "Farbe" : "Hintergrund") { hex, first in
                    model.editSelected(undo: first) { $0.color = hex }
                }
                if e.kind == .text { textOptions(e) }
                if e.kind == .rect || e.kind == .image { radius(e) }
                if e.kind == .image {
                    IconButton(symbol: "photo.on.rectangle", label: "Bild austauschen", size: 34) { model.replaceImage() }
                }
                if !inPreview {
                    IconButton(symbol: "square.2.layers.3d.top.filled", label: "Nach vorn", size: 34) { model.reorder(1) }
                    IconButton(symbol: "square.2.layers.3d.bottom.filled", label: "Nach hinten", size: 34) { model.reorder(-1) }
                }
            } else if let s = model.selectedScreen {
                ColorButton(hex: s.background, label: "Hintergrund") { hex, first in
                    if first { model.pushUndo() }
                    model.updateScreen(s.id) { $0.background = hex }
                }
                IconButton(symbol: "plus.square.on.square", label: "Duplizieren", size: 34) { model.duplicateSelection() }
            }
            if !inPreview || model.selectedElement != nil {
                IconButton(symbol: "trash", label: "Löschen", size: 34) { model.deleteSelection() }
            }
        }
        .padding(5)
        .floating()
        .fixedSize()
    }

    @ViewBuilder private func textOptions(_ e: Element) -> some View {
        if inPreview {
            TextField("Text", text: Binding(get: { e.text }, set: { t in model.editSelected(undo: false) { $0.text = t } }), axis: .vertical)
                .textFieldStyle(.plain).lineLimit(1...3).frame(width: 190)
                .font(.system(size: Theme.normal))
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 8))
        } else {
            IconButton(symbol: "pencil", label: "Text ändern", size: 34) { model.editingText = e.id }
        }
        IconButton(symbol: "textformat.size.smaller", label: "Kleiner", size: 34) { model.editSelected { $0.fontSize = max(8, $0.fontSize - 1) } }
        Text("\(Int(e.fontSize))").font(.system(size: Theme.normal)).monospacedDigit().foregroundStyle(Theme.text).frame(width: 22)
        IconButton(symbol: "textformat.size.larger", label: "Größer", size: 34) { model.editSelected { $0.fontSize = min(120, $0.fontSize + 1) } }
        IconButton(symbol: "bold", label: "Fett", size: 34, isOn: e.weight >= 600) { model.editSelected { $0.weight = $0.weight >= 600 ? 400 : 700 } }
        IconButton(symbol: "text.align\(e.align.rawValue)", label: "Ausrichtung", size: 34) {
            model.editSelected { $0.align = $0.align == .left ? .center : $0.align == .center ? .right : .left }
        }
    }

    private func radius(_ e: Element) -> some View {
        let largest = min(e.w, e.h) / 2
        return HStack(spacing: 8) {
            Image(systemName: "square.dashed").foregroundStyle(Theme.quiet)
            Slider(value: Binding(get: { min(e.radius, largest) }, set: { v in model.editSelected(undo: false) { $0.radius = v.rounded() } }),
                   in: 0...max(1, largest)) { editing in if editing { model.pushUndo() } }
                .controlSize(.small).tint(Theme.quiet).frame(width: 110)
                .accessibilityLabel("Eckenradius")
        }
        .padding(.horizontal, 8)
        .help("Eckenradius")
    }
}

struct ColorButton: View {
    let hex: String
    let label: String
    /// Zweiter Wert: true beim ersten Mal, damit ein Rückgängig-Schritt entsteht
    let change: (String, Bool) -> Void
    @State private var open = false
    @State private var changing = false

    var body: some View {
        Button { open = true } label: {
            HStack(spacing: 8) {
                Circle().fill(Color(hex: hex)).overlay(Circle().strokeBorder(.white.opacity(0.2))).frame(width: 20, height: 20)
                Text(label).font(.system(size: Theme.normal)).foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 8).frame(height: 34).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $open, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(28), spacing: 8), count: 6), spacing: 8) {
                    ForEach(Theme.swatches, id: \.self) { s in
                        Button { change(s, true); open = false } label: {
                            Circle().fill(Color(hex: s))
                                .overlay(Circle().strokeBorder(s == hex ? Theme.selection : .white.opacity(0.18), lineWidth: s == hex ? 2.5 : 1))
                                .frame(width: 28, height: 28)
                        }
                        .buttonStyle(.plain).accessibilityLabel(s)
                    }
                }
                ColorPicker("Eigene Farbe", selection: Binding(
                    get: { Color(hex: hex) },
                    set: { new in
                        guard let c = NSColor(new).usingColorSpace(.sRGB) else { return }
                        change(Hex.string(c.redComponent, c.greenComponent, c.blueComponent), !changing)
                        changing = true
                    }), supportsOpacity: false)
                    .font(.system(size: Theme.normal))
            }
            .padding(14)
            .onDisappear { changing = false }
        }
        .help(label)
    }
}
