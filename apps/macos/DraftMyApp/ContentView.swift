import DraftKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                if model.sidebarVisible { SidebarView() }
                VStack(spacing: 0) {
                    TopBar()
                    workspace
                }
            }
            if model.previewing != nil { PreviewView().transition(.opacity) }
            if let toast = model.toast { ToastView(toast: toast) }
        }
        .background(Theme.canvas)
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.15), value: model.previewing)
        .animation(.easeOut(duration: 0.15), value: model.toast)
        .sheet(isPresented: $model.showExport) { ExportView() }
    }

    private var workspace: some View {
        ZStack(alignment: .topLeading) {
            CanvasView()
            if model.page?.screens.isEmpty ?? true, model.slashAt == nil { EmptyHint() }
            fillSwitch
            if model.previewing == nil {
                VStack(spacing: 10) {
                    Spacer()
                    if model.selection.screen != nil { PropertyBar() }
                    ToolBar()
                }
                .padding(.bottom, 18)
                .frame(maxWidth: .infinity)
            }
            if let p = model.slashAt {
                SlashMenu()
                    .offset(x: min(max(8, p.x), max(8, model.canvasSize.width - 296)),
                            y: min(max(8, p.y), max(8, model.canvasSize.height - 400)))
            }
        }
        .clipped()
    }

    /// Leer / Gefüllt über dem Rahmen
    @ViewBuilder private var fillSwitch: some View {
        let id = model.hoveredScreen ?? model.selection.screen
        if model.slashAt == nil, let s = model.page?.screens.first(where: { $0.id == id }), s.size.width * model.scale > 190 {
            HStack(spacing: 0) {
                Button("Leer") { model.setFilled(s.id, false) }
                Button("Gefüllt") { model.setFilled(s.id, true) }
            }
            .buttonStyle(SwitchButton())
            .background(Theme.raised, in: RoundedRectangle(cornerRadius: 8))
            .fixedSize()
            .frame(width: s.size.width * model.scale, alignment: .trailing)
            .offset(x: model.offset.x + s.x * model.scale, y: model.offset.y + (s.y - 9) * model.scale - 32)
        }
    }
}

private struct SwitchButton: ButtonStyle {
    @State private var hover = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: Theme.small, weight: .medium))
            .foregroundStyle(hover ? Theme.text : Theme.quiet)
            .padding(.horizontal, 10).frame(height: 25)
            .background(hover ? Theme.active : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
            .onHover { hover = $0 }
    }
}

struct TopBar: View {
    @EnvironmentObject var model: AppModel
    @FocusState private var editingTitle: Bool

    var body: some View {
        HStack(spacing: 4) {
            IconButton(symbol: "sidebar.left", label: "Seitenleiste") { model.sidebarVisible.toggle() }
            if let page = model.page {
                TextField("Ohne Titel", text: Binding(get: { page.title }, set: { model.setTitle($0, of: page.id) }))
                    .textFieldStyle(.plain)
                    .font(.system(size: Theme.normal, weight: .medium))
                    .foregroundStyle(Theme.text)
                    .focused($editingTitle)
                    .onSubmit { editingTitle = false }
                    .onChange(of: editingTitle) { _, now in if now { model.pushUndo() } }
                    .padding(.leading, 6)
                IconButton(symbol: "arrow.uturn.backward", label: "Rückgängig") { model.undo() }
                    .disabled(!model.canUndo).opacity(model.canUndo ? 1 : 0.4)
                Button("Exportieren") { model.showExport = true }
                    .buttonStyle(QuietButton())
                    .disabled(page.screens.isEmpty).opacity(page.screens.isEmpty ? 0.4 : 1)
                Menu { PageMenu(page: page) } label: {
                    Image(systemName: "ellipsis").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.quiet)
                        .frame(width: 30, height: 30).contentShape(Rectangle())
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel("Mehr")
            } else {
                Spacer()
            }
        }
        .padding(.leading, model.sidebarVisible ? 10 : 84) // Platz für die Fensterknöpfe
        .padding(.trailing, 10)
        .frame(height: 46)
    }
}

/// Leere Seite: eine Taste, die zeigt, wie es losgeht
struct EmptyHint: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        VStack(spacing: 18) {
            Button { model.page == nil ? model.newPage() : model.openSlash() } label: {
                Text("/").font(.system(size: 36, weight: .medium)).foregroundStyle(Theme.text)
                    .frame(width: 84, height: 80)
                    .background(Theme.raised, in: RoundedRectangle(cornerRadius: 18))
                    .background(Theme.sidebar, in: RoundedRectangle(cornerRadius: 18).offset(y: 5))
            }
            .buttonStyle(.plain)
            Text("Tippe / für einen Handy-Rahmen").font(.system(size: Theme.normal)).foregroundStyle(Theme.quiet)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 60)
    }
}

struct ToolBar: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        HStack(spacing: 4) {
            IconButton(symbol: "plus", label: "Einfügen ( / )", size: 38) { model.openSlash() }
            IconButton(symbol: "textformat", label: "Text", size: 38) { model.insertText() }
            Menu {
                Button("Fläche") { model.insertRect() }
                Button("Kreis") { model.insertEllipse() }
                Menu("Symbol") { ForEach(Icons.all, id: \.id) { i in Button(i.title) { model.insertIcon(i.id) } } }
            } label: {
                Image(systemName: "square.on.circle").font(.system(size: 17.5, weight: .medium)).foregroundStyle(Theme.quiet)
                    .frame(width: 38, height: 38).contentShape(Rectangle())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().help("Formen").accessibilityLabel("Formen")
            IconButton(symbol: "photo", label: "Bild", size: 38) { model.insertImage() }
            Button { model.startPreview() } label: {
                Image(systemName: "play.fill").font(.system(size: 15)).foregroundStyle(Theme.onPlay)
                    .frame(width: 54, height: 38)
                    .background(Theme.play, in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain).help("Vorschau").accessibilityLabel("Vorschau")
            .padding(.leading, 4)
        }
        .padding(6)
        .floating()
    }
}

struct ToastView: View {
    @EnvironmentObject var model: AppModel
    let toast: Toast
    var body: some View {
        HStack(spacing: 6) {
            Text(toast.text).padding(.leading, 6)
            if toast.canUndo {
                Button("Rückgängig") { model.undo() }.buttonStyle(.plain).fontWeight(.semibold).padding(.horizontal, 6)
            }
        }
        .font(.system(size: Theme.normal))
        .foregroundStyle(Theme.canvas)
        .padding(.horizontal, 8).frame(minHeight: 36)
        .background(Theme.text, in: RoundedRectangle(cornerRadius: 11))
        .frame(maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 136)
        .transition(.opacity)
    }
}
