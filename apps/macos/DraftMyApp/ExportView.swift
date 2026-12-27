import AppKit
import DraftKit
import SwiftUI
import UniformTypeIdentifiers

struct ExportView: View {
    @EnvironmentObject var model: AppModel
    @State private var all = false
    @State private var figmaDone = false

    private var screens: [Screen] {
        guard let page = model.page else { return [] }
        return all ? page.screens : [model.targetScreen].compactMap { $0 }
    }

    private var fileName: String {
        let title = model.page?.displayTitle ?? "Export"
        return (all ? title : "\(title) \(screens.first?.name ?? "")").replacingOccurrences(of: "/", with: "-")
    }

    private var formats: [(String, UTType)] {
        [("PNG", UTType.png), ("JPEG", .jpeg), ("WebP", .webP)].filter { Renderer.canWrite($0.1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if figmaDone { figmaMessage } else { choices }
        }
        .padding(20)
        .frame(width: 400)
        .background(Theme.sidebar)
        .preferredColorScheme(.dark)
        .onExitCommand { model.showExport = false }
    }

    @ViewBuilder private var choices: some View {
        HStack {
            Text("Exportieren").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.text)
            Spacer()
            IconButton(symbol: "xmark", label: "Schließen") { model.showExport = false }
        }
        if (model.page?.screens.count ?? 0) > 1 {
            Picker("Umfang", selection: $all) {
                Text(model.targetScreen?.name ?? "Screen").tag(false)
                Text("Alle \(model.page?.screens.count ?? 0) Screens").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden()
        }
        VStack(spacing: 2) {
            ExportRow(symbol: "square.on.square", title: "Für Figma kopieren", action: copyForFigma)
            ExportRow(symbol: "doc.text", title: "HTML-Datei", action: saveHTML)
            ExportRow(symbol: "folder", title: "HTML-Projekt", meta: "ZIP", action: saveProject)
            HStack(spacing: 12) {
                Image(systemName: "photo").frame(width: 20).foregroundStyle(Theme.quiet)
                Text("Bild").foregroundStyle(Theme.text)
                Spacer()
                ForEach(formats, id: \.0) { f in Button(f.0) { saveImages(f.1) }.buttonStyle(QuietButton()) }
            }
            .font(.system(size: Theme.normal))
            .padding(.leading, 12).frame(height: 44)
        }
        .padding(.horizontal, -8)
    }

    @ViewBuilder private var figmaMessage: some View {
        Text(all ? "\(screens.count) Screens kopiert" : "Screen kopiert").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.text)
        Text("Öffne Figma und drücke ⌘V.").font(.system(size: Theme.normal)).foregroundStyle(Theme.quiet)
        HStack {
            Spacer()
            Button("Fertig") { model.showExport = false }.buttonStyle(QuietButton())
            Button("Figma öffnen") {
                let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.figma.Desktop")
                NSWorkspace.shared.open(app ?? URL(string: "https://www.figma.com/files")!)
                model.showExport = false
            }
            .buttonStyle(QuietButton(strong: true))
        }
    }

    private func copyForFigma() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Export.svg(screens, images: model.store.imageData), forType: .string)
        figmaDone = true
    }

    /// Schließt erst das Fenster, dann öffnet sich der Speichern-Dialog.
    private func finish(_ data: Data?, _ name: String, _ type: UTType) {
        model.showExport = false
        guard let data else { model.show("Der Export hat nicht geklappt"); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { model.save(data, name: name, type: type) }
    }

    private func saveHTML() {
        finish(Data(Export.html(screens, title: fileName, images: model.store.imageData).utf8), "index.html", .html)
    }

    private func saveProject() {
        finish(Zip.archive(Export.project(screens, title: fileName, images: model.store.imageData)), "\(fileName).zip", .zip)
    }

    private func saveImages(_ type: UTType) {
        let end = type == .jpeg ? "jpg" : type.preferredFilenameExtension ?? "png"
        let files: [(path: String, data: Data)] = screens.enumerated().compactMap { i, s in
            guard let image = Renderer.image(s, images: model.store.image), let data = Renderer.encode(image, as: type) else { return nil }
            return ("\(i + 1) \(s.name).\(end)", data)
        }
        if files.count > 1 { finish(Zip.archive(files), "\(fileName).zip", .zip) }
        else { finish(files.first?.data, "\(fileName).\(end)", type) }
    }
}

private struct ExportRow: View {
    let symbol: String, title: String
    var meta = ""
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol).frame(width: 20).foregroundStyle(Theme.quiet)
                Text(title).foregroundStyle(Theme.text)
                Spacer()
                Text(meta).font(.system(size: Theme.small)).foregroundStyle(Theme.quiet)
            }
            .font(.system(size: Theme.normal))
            .padding(.horizontal, 12).frame(height: 44)
            .background(hover ? Theme.active : .clear, in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}
