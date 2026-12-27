import DraftKit
import SwiftUI

/// Vorschläge nach „/“: tippen zum Suchen, Pfeiltasten zum Wählen, Enter zum Einfügen.
struct SlashMenu: View {
    @EnvironmentObject var model: AppModel
    @State private var query = ""
    @State private var index = 0
    @FocusState private var focused: Bool

    private struct Item: Identifiable {
        let id: String, group: String, title: String, meta: String, symbol: String
        var words = ""
        let run: () -> Void
    }

    private var items: [Item] {
        var all = Device.all.map { d in
            Item(id: d.id, group: d.platform.rawValue, title: d.name, meta: "\(Int(d.size.width)) × \(Int(d.size.height))",
                 symbol: d.platform == .iPhone ? "iphone" : "smartphone", words: "handy rahmen \(d.platform.rawValue)") { model.insert(d) }
        }
        all += [
            Item(id: "text", group: "Elemente", title: "Text", meta: "", symbol: "textformat", words: "titel überschrift") { model.insertText() },
            Item(id: "rect", group: "Elemente", title: "Fläche", meta: "", symbol: "rectangle", words: "form card button knopf") { model.insertRect() },
            Item(id: "ellipse", group: "Elemente", title: "Kreis", meta: "", symbol: "circle", words: "form") { model.insertEllipse() },
            Item(id: "image", group: "Elemente", title: "Bild", meta: "", symbol: "photo", words: "foto") { model.insertImage() },
        ]
        all += Icons.all.map { i in
            Item(id: "icon-\(i.id)", group: "Symbole", title: i.title, meta: "", symbol: "star.square", words: "symbol icon") { model.insertIcon(i.id) }
        }
        let q = query.lowercased().trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? all : all.filter { "\($0.title) \($0.words)".lowercased().contains(q) }
    }

    var body: some View {
        let list = items
        VStack(spacing: 6) {
            TextField("Suchen", text: $query)
                .textFieldStyle(.plain).focused($focused)
                .font(.system(size: Theme.normal))
                .padding(.horizontal, 10).frame(height: 32)
                .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 8))
                .onChange(of: query) { index = 0 }
                .onSubmit { if let item = list[safe: index] { item.run() } }
                .onKeyPress(.downArrow) { index = min(index + 1, max(0, list.count - 1)); return .handled }
                .onKeyPress(.upArrow) { index = max(index - 1, 0); return .handled }
                .onExitCommand { model.slashAt = nil }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 1) {
                        ForEach(Array(list.enumerated()), id: \.element.id) { i, item in
                            if i == 0 || list[i - 1].group != item.group {
                                Text(item.group).font(.system(size: Theme.small, weight: .medium)).foregroundStyle(Theme.quiet)
                                    .padding(.leading, 8).padding(.top, i == 0 ? 2 : 10).padding(.bottom, 3)
                            }
                            row(item, active: i == index).id(item.id)
                                .onHover { if $0 { index = i } }
                        }
                        if list.isEmpty {
                            Text("Nichts gefunden").foregroundStyle(Theme.quiet).font(.system(size: Theme.normal)).padding(8)
                        }
                    }
                }
                .scrollIndicators(.never)
                .onChange(of: index) { if let item = list[safe: index] { proxy.scrollTo(item.id) } }
            }
        }
        .padding(6)
        .frame(width: 280, height: 380)
        .floating(12)
        .onAppear { focused = true }
    }

    private func row(_ item: Item, active: Bool) -> some View {
        Button(action: item.run) {
            HStack(spacing: 9) {
                Image(systemName: item.symbol).frame(width: 18).foregroundStyle(Theme.quiet)
                Text(item.title).foregroundStyle(Theme.text)
                Spacer()
                Text(item.meta).font(.system(size: Theme.small)).monospacedDigit().foregroundStyle(Theme.quiet)
            }
            .font(.system(size: Theme.normal))
            .padding(.horizontal, 8).frame(height: 32)
            .background(active ? Theme.active : .clear, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
