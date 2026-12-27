import AppKit
import DraftKit
import SwiftUI

/// Vorschau wie eine echte App: ein Screen, sonst nichts.
struct PreviewView: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("vorschauHinweisGesehen") private var hintSeen = false
    @State private var showClose = false
    @State private var pen: (point: CGPoint, element: UUID)?

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Color.black
                if let screen = model.selectedScreen {
                    PreviewCanvas(screen: screen, model: model, editing: model.previewEditing, selected: model.previewEditing ? model.selection.element : nil,
                                  onTap: tap, onHold: hold)
                }
                if let pen {
                    Button {
                        self.pen = nil; showClose = false
                        model.editInPreview(pen.element)
                    } label: { Label("Bearbeiten", systemImage: "pencil") }
                        .buttonStyle(QuietButton()).padding(4).floating(12)
                        .fixedSize()
                        .offset(x: min(max(8, pen.point.x - 62), geo.size.width - 140), y: max(8, pen.point.y - 56))
                }
                if showClose, !model.previewEditing {
                    IconButton(symbol: "xmark", label: "Vorschau schließen", size: 36) { model.closePreview() }
                        .background(Theme.raised, in: RoundedRectangle(cornerRadius: 10))
                        .padding(.leading, 20).padding(.top, 48)
                }
                if model.previewEditing { editBars }
                if !hintSeen, !model.previewEditing { hint }
            }
        }
        .ignoresSafeArea()
        .onExitCommand { model.closePreview() }
        .confirmationDialog("Änderungen speichern?", isPresented: $model.askToSavePreview) {
            Button("Speichern") { model.savePreview() }
            Button("Verwerfen", role: .destructive) { model.resetPreview(); model.savePreview() }
            Button("Weiter bearbeiten", role: .cancel) {}
        }
    }

    private var editBars: some View {
        VStack {
            HStack(spacing: 4) {
                Button("Zurücksetzen") { model.resetPreview() }.buttonStyle(QuietButton())
                Button("Speichern") { model.savePreview() }.buttonStyle(QuietButton(strong: true))
            }
            .padding(5).floating()
            .padding(.top, 16)
            Spacer()
            if model.selection.element != nil { PropertyBar(inPreview: true).padding(.bottom, 20) }
        }
        .frame(maxWidth: .infinity)
    }

    private var hint: some View {
        HStack(spacing: 10) {
            Text("Vorschau. Zum Beenden auf den Bildschirm klicken.").font(.system(size: Theme.normal)).foregroundStyle(Theme.text)
            Button("OK") { hintSeen = true }.buttonStyle(QuietButton())
        }
        .padding(.leading, 14).padding(.trailing, 5).padding(.vertical, 5)
        .floating()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 24)
    }

    private func tap(_ element: UUID?) {
        if model.previewEditing { model.selection.element = element; return }
        if pen != nil { pen = nil; return }
        hintSeen = true
        showClose.toggle()
    }

    private func hold(_ point: CGPoint, _ element: UUID) {
        if model.previewEditing { model.selection.element = element } else { pen = (point, element) }
    }
}

struct PreviewCanvas: NSViewRepresentable {
    let screen: Screen
    let model: AppModel
    let editing: Bool
    let selected: UUID?
    let onTap: (UUID?) -> Void
    let onHold: (CGPoint, UUID) -> Void
    func makeNSView(context: Context) -> PreviewNSView { PreviewNSView() }
    func updateNSView(_ view: PreviewNSView, context: Context) {
        view.content = self
        view.needsDisplay = true
    }
}

final class PreviewNSView: NSView {
    var content: PreviewCanvas?
    private var timer: Timer?
    private var held = false

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); window?.makeFirstResponder(self) }
    override func setFrameSize(_ newSize: NSSize) { super.setFrameSize(newSize); needsDisplay = true }

    /// Originalgröße, und nur wenn der Platz fehlt kleiner. Beim Bearbeiten bleibt oben und unten Platz für die Leisten.
    var layout: (origin: CGPoint, scale: CGFloat) {
        guard let size = content?.screen.size else { return (.zero, 1) }
        let top: CGFloat = content?.editing == true ? 68 : 12, bottom: CGFloat = content?.editing == true ? 80 : 12
        let height = bounds.height - top - bottom
        let scale = min(1, height / size.height, bounds.width / size.width)
        return (CGPoint(x: (bounds.width - size.width * scale) / 2, y: top + (height - size.height * scale) / 2), scale)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext, let content else { return }
        c.setFillColor(CGColor(gray: 0, alpha: 1)); c.fill(bounds)
        let (origin, scale) = layout, d = content.screen.device
        c.translateBy(x: origin.x, y: origin.y)
        c.scaleBy(x: scale, y: scale)
        c.saveGState()
        c.addPath(CGPath(roundedRect: CGRect(origin: .zero, size: d.size), cornerWidth: d.corner, cornerHeight: d.corner, transform: nil))
        c.clip()
        Renderer.draw(content.screen, in: c, images: content.model.store.image)
        drawCutout(d, c)
        c.restoreGState()
        if let e = content.screen.elements.first(where: { $0.id == content.selected }) {
            c.setStrokeColor(NSColor(Theme.selection).cgColor); c.setLineWidth(2 / scale)
            c.stroke(e.rect.insetBy(dx: -3, dy: -3))
        }
    }

    private func element(at p: CGPoint) -> UUID? {
        let (origin, scale) = layout
        let local = CGPoint(x: (p.x - origin.x) / scale, y: (p.y - origin.y) / scale)
        return content?.screen.elements.last { $0.rect.insetBy(dx: -2, dy: -2).contains(local) }?.id
    }

    private func hold(at p: CGPoint) {
        guard let id = element(at: p) else { return }
        held = true
        content?.onHold(p, id)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let p = convert(event.locationInWindow, from: nil)
        held = false
        timer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.hold(at: p) }
        }
    }

    override func mouseUp(with event: NSEvent) {
        timer?.invalidate()
        if !held { content?.onTap(element(at: convert(event.locationInWindow, from: nil))) }
    }

    override func rightMouseDown(with event: NSEvent) { hold(at: convert(event.locationInWindow, from: nil)) }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { content?.model.closePreview() } else { super.keyDown(with: event) }
    }
}
