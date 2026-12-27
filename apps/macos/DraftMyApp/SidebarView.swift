import DraftKit
import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Draft My App").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text)
                Spacer()
                Menu {
                    Button("Neue Seite") { model.newPage() }
                    Button("Neuer Ordner") { model.newFolder() }
                    Button("Neuer Abschnitt") { model.newSection() }
                } label: {
                    Image(systemName: "plus").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                } primaryAction: { model.newPage() }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                    .frame(width: 30, height: 30)
                    .help("Neue Seite. Gedrückt halten für Ordner und Abschnitte.")
            }
            .padding(.leading, 10).padding(.trailing, 2)
            .padding(.top, 40).padding(.bottom, 6)

            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    let pinned = model.library.pages.filter(\.pinned)
                    if !pinned.isEmpty {
                        heading("Angepinnt")
                        ForEach(pinned) { PageRow(page: $0) }
                        heading("Seiten")
                    }
                    contents(of: nil)
                    ForEach(model.library.sections) { section in
                        SectionRow(section: section)
                        contents(of: section.id)
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.never)
        }
        .padding(.horizontal, 8)
        .frame(width: Theme.sidebarWidth)
        .frame(maxHeight: .infinity)
        .background(Theme.sidebar)
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.system(size: Theme.small, weight: .medium)).foregroundStyle(Theme.quiet)
            .padding(.leading, 10).padding(.top, 14).padding(.bottom, 4)
    }

    @ViewBuilder private func contents(of section: UUID?) -> some View {
        ForEach(model.library.folders.filter { $0.sectionID == section }) { folder in
            FolderRow(folder: folder)
            if folder.isOpen {
                ForEach(model.library.pages.filter { $0.folderID == folder.id }) { PageRow(page: $0, indent: 18) }
            }
        }
        ForEach(model.library.pages.filter { $0.folderID == nil && $0.sectionID == section }) { PageRow(page: $0) }
    }
}

/// Grundform jeder Zeile: Symbol, Name, Umbenennen, Menü
private struct Row<Items: View>: View {
    @EnvironmentObject var model: AppModel
    let id: UUID
    let symbol: String?
    let title: String
    var editable: String?
    var active = false
    var faded = false
    var indent: CGFloat = 0
    var onDrop: ((UUID) -> Void)?
    let action: () -> Void
    @ViewBuilder let menu: () -> Items
    @State private var hover = false
    @State private var targeted = false
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 12.5)).frame(width: 16).foregroundStyle(Theme.quiet)
            }
            if model.renaming == id {
                TextField("Name", text: $draft)
                    .textFieldStyle(.plain).focused($focused)
                    .onSubmit(finish)
                    .onExitCommand { model.renaming = nil }
                    .onChange(of: focused) { _, now in if !now { finish() } }
                    .onAppear { draft = editable ?? title; focused = true }
            } else {
                Text(title).lineLimit(1).truncationMode(.tail)
            }
            Spacer(minLength: 0)
            if hover && model.renaming != id {
                Menu { menu() } label: { Image(systemName: "ellipsis").foregroundStyle(Theme.quiet) }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel("Mehr")
            }
        }
        .font(.system(size: symbol == nil ? Theme.small : Theme.normal, weight: symbol == nil ? .medium : .regular))
        .foregroundStyle(faded || symbol == nil ? Theme.quiet : Theme.text)
        .padding(.leading, 10 + indent).padding(.trailing, 8)
        .frame(height: Theme.row)
        .background(active || targeted || (hover && symbol != nil) ? Theme.active.opacity(active || targeted ? 1 : 0.6) : .clear,
                    in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
        .onHover { hover = $0 }
        .contextMenu { menu() }
        .draggable(id.uuidString)
        .dropDestination(for: String.self) { items, _ in
            guard let onDrop, let moved = items.first.flatMap(UUID.init(uuidString:)), moved != id else { return false }
            onDrop(moved)
            return true
        } isTargeted: { targeted = $0 && onDrop != nil }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func finish() {
        guard model.renaming == id else { return }
        model.renaming = nil
        if draft != (editable ?? title) { model.pushUndo(); model.setTitle(draft, of: id) }
    }
}

private struct SectionRow: View {
    @EnvironmentObject var model: AppModel
    let section: PageSection
    var body: some View {
        Row(id: section.id, symbol: nil, title: section.name,
            onDrop: { model.move($0, toFolder: nil, section: section.id) }, action: {}) {
            Button("Neue Seite") { model.newPage(section: section.id) }
            Button("Neuer Ordner") { model.newFolder(in: section.id) }
            Divider()
            Button("Umbenennen") { model.renaming = section.id }
            Button("Löschen", role: .destructive) { model.deleteContainer(section.id) }
        }
        .padding(.top, 12)
    }
}

private struct FolderRow: View {
    @EnvironmentObject var model: AppModel
    let folder: Folder
    var body: some View {
        Row(id: folder.id, symbol: folder.isOpen ? "folder" : "folder.fill", title: folder.name,
            onDrop: { model.move($0, toFolder: folder.id) }, action: { model.toggleFolder(folder.id) }) {
            Button("Neue Seite") { model.newPage(in: folder.id) }
            Menu("In Abschnitt verschieben") {
                Button("Kein Abschnitt") { model.move(folder.id, toFolder: nil) }
                ForEach(model.library.sections) { s in
                    Button(s.name) { model.move(folder.id, toFolder: nil, section: s.id) }
                }
            }
            Divider()
            Button("Umbenennen") { model.renaming = folder.id }
            Button("Löschen", role: .destructive) { model.deleteContainer(folder.id) }
        }
    }
}

private struct PageRow: View {
    @EnvironmentObject var model: AppModel
    let page: Page
    var indent: CGFloat = 0
    var body: some View {
        Row(id: page.id, symbol: "iphone", title: page.displayTitle, editable: page.title,
            active: model.pageID == page.id, faded: page.title.isEmpty, indent: indent,
            action: { model.open(page.id) }) { PageMenu(page: page) }
    }
}

/// Das Drei-Punkte-Menü einer Seite, in der Seitenleiste und oben rechts gleich
struct PageMenu: View {
    @EnvironmentObject var model: AppModel
    let page: Page
    var body: some View {
        Button(page.pinned ? "Lösen" : "Anpinnen") { model.togglePin(page.id) }
        Menu("In Ordner verschieben") {
            Button("Kein Ordner") { model.move(page.id, toFolder: nil) }
            ForEach(model.library.folders) { f in Button(f.name) { model.move(page.id, toFolder: f.id) } }
            if !model.library.sections.isEmpty {
                Divider()
                ForEach(model.library.sections) { s in Button(s.name) { model.move(page.id, toFolder: nil, section: s.id) } }
            }
        }
        Button("Duplizieren") { model.duplicatePage(page.id) }
        Button("Umbenennen") { model.sidebarVisible = true; model.renaming = page.id }
        Divider()
        Button("Löschen", role: .destructive) { model.deletePage(page.id) }
    }
}
