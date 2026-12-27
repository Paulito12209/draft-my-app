import AppKit
import DraftKit
import SwiftUI

/// Bindet die Zeichenfläche (AppKit) in SwiftUI ein.
struct CanvasView: NSViewRepresentable {
    @EnvironmentObject var model: AppModel
    func makeNSView(context: Context) -> CanvasNSView { CanvasNSView(model: model) }
    func updateNSView(_ view: CanvasNSView, context: Context) { view.refresh() }
}

/// Zeichnet alle Screens und verarbeitet Maus, Trackpad und Tastatur.
final class CanvasNSView: NSView, NSTextViewDelegate {
    private let model: AppModel
    private var editor: NSTextView?
    private var editorID: UUID?
    private var tracking: NSTrackingArea?
    private var guideX: CGFloat?
    private let bezel: CGFloat = 9
    private let labelHeight: CGFloat = 34

    private enum Drag {
        case none
        case pan
        case screen(UUID, CGPoint)
        case element(UUID, screen: UUID, starts: [UUID: CGPoint])
        case resize(UUID, screen: UUID, corner: Int, start: CGRect)
    }
    private var drag = Drag.none
    private var dragStart = CGPoint.zero
    private var moved = false
    private var spaceDown = false

    init(model: AppModel) {
        self.model = model
        super.init(frame: .zero)
        setAccessibilityLabel("Zeichenfläche")
        setAccessibilityRole(.layoutArea)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func setFrameSize(_ size: NSSize) {
        let first = frame.width < 10
        super.setFrameSize(size)
        guard size.width > 10 else { return }
        DispatchQueue.main.async { [self] in
            model.canvasSize = size
            if first { model.zoomToFit() }
        }
    }

    func refresh() {
        needsDisplay = true
        syncEditor()
    }

    // MARK: Zeichnen

    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.setFillColor(NSColor(Theme.canvas).cgColor)
        c.fill(bounds)
        drawDots(c)
        guard let page = model.page else { return }
        for screen in page.screens { drawScreen(screen, c) }
        if model.editingText == nil { drawSelection(c) }
        if let x = guideX {
            c.setFillColor(NSColor(Theme.selection).cgColor)
            c.fill(CGRect(x: x - 0.5, y: 0, width: 1, height: bounds.height))
        }
    }

    private func drawDots(_ c: CGContext) {
        var step = 24 * model.scale
        while step < 16 { step *= 2 }
        while step > 40 { step /= 2 }
        c.setFillColor(NSColor(Theme.dots).cgColor)
        var y = model.offset.y.truncatingRemainder(dividingBy: step) - step
        while y < bounds.height + step {
            var x = model.offset.x.truncatingRemainder(dividingBy: step) - step
            while x < bounds.width + step {
                c.fillEllipse(in: CGRect(x: x - 0.9, y: y - 0.9, width: 1.8, height: 1.8))
                x += step
            }
            y += step
        }
    }

    private func drawScreen(_ screen: Screen, _ c: CGContext) {
        guard viewRect(screen.frame).insetBy(dx: -40, dy: -40).intersects(bounds) else { return }
        let d = screen.device, selected = model.selection.screen == screen.id
        let rect = CGRect(origin: .zero, size: screen.size)
        c.saveGState()
        c.translateBy(x: model.offset.x + screen.x * model.scale, y: model.offset.y + screen.y * model.scale)
        c.scaleBy(x: model.scale, y: model.scale)

        // Gehäuse
        let outer = CGPath(roundedRect: rect.insetBy(dx: -bezel, dy: -bezel), cornerWidth: d.corner + bezel,
                           cornerHeight: d.corner + bezel, transform: nil)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: -18 * model.scale), blur: 50 * model.scale, color: NSColor.black.withAlphaComponent(0.45).cgColor)
        c.setFillColor(Hex.cgColor("#080C0C")); c.addPath(outer); c.fillPath()
        c.restoreGState()
        c.setStrokeColor(Hex.cgColor("#465556")); c.setLineWidth(1.5); c.addPath(outer); c.strokePath()

        c.addPath(CGPath(roundedRect: rect, cornerWidth: d.corner, cornerHeight: d.corner, transform: nil)); c.clip()
        Renderer.draw(screen, in: c, images: model.store.image, hiding: model.editingText)
        drawCutout(d, c)
        c.restoreGState()

        let label = NSAttributedString(string: screen.name, attributes: [
            .font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
            .foregroundColor: NSColor(selected ? Theme.text : Theme.quiet),
        ])
        let frame = viewRect(screen.frame)
        label.draw(at: CGPoint(x: frame.minX, y: frame.minY - bezel * model.scale - 25))
    }

    private func viewRect(_ r: CGRect) -> CGRect {
        CGRect(x: model.offset.x + r.minX * model.scale, y: model.offset.y + r.minY * model.scale,
               width: r.width * model.scale, height: r.height * model.scale)
    }

    private func drawSelection(_ c: CGContext) {
        guard let screen = model.selectedScreen else { return }
        c.setStrokeColor(NSColor(Theme.selection).cgColor)
        if let e = model.selectedElement {
            let r = viewRect(e.rect.offsetBy(dx: screen.x, dy: screen.y))
            c.setLineWidth(1.5); c.stroke(r)
            for h in handles(r) {
                let dot = CGRect(x: h.x - 4.5, y: h.y - 4.5, width: 9, height: 9)
                c.setFillColor(.white); c.fillEllipse(in: dot); c.strokeEllipse(in: dot)
            }
        } else {
            let inset = -(bezel + 3) * model.scale, r = viewRect(screen.frame).insetBy(dx: inset, dy: inset)
            let radius = min((screen.device.corner + bezel + 3) * model.scale, r.width / 2)
            c.setLineWidth(2)
            c.addPath(CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)); c.strokePath()
        }
    }

    /// Ecken in der Reihenfolge oben links, oben rechts, unten links, unten rechts
    private func handles(_ r: CGRect) -> [CGPoint] {
        [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)]
    }

    // MARK: Treffer

    private func world(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (p.x - model.offset.x) / model.scale, y: (p.y - model.offset.y) / model.scale)
    }

    private func screen(at p: CGPoint) -> Screen? {
        model.page?.screens.last { s in
            var r = viewRect(s.frame).insetBy(dx: -bezel * model.scale, dy: -bezel * model.scale)
            r.origin.y -= labelHeight; r.size.height += labelHeight
            return r.contains(p)
        }
    }

    // MARK: Maus

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if model.slashAt != nil { model.slashAt = nil }
        endEditing()
        window?.makeFirstResponder(self)
        dragStart = p; moved = false; drag = .none
        if spaceDown { drag = .pan; NSCursor.closedHand.set(); return }

        if let e = model.selectedElement, let s = model.selectedScreen {
            let r = viewRect(e.rect.offsetBy(dx: s.x, dy: s.y))
            if let i = handles(r).firstIndex(where: { hypot($0.x - p.x, $0.y - p.y) < 9 }) {
                drag = .resize(e.id, screen: s.id, corner: i, start: e.rect); return
            }
        }
        guard let s = screen(at: p) else {
            model.selection = Selection()
            drag = .pan
            return
        }
        let w = world(p), local = CGPoint(x: w.x - s.x, y: w.y - s.y)
        if let e = s.elements.last(where: { $0.rect.insetBy(dx: -2, dy: -2).contains(local) }) {
            model.selection = Selection(screen: s.id, element: e.id)
            if event.clickCount == 2, e.kind == .text { model.editingText = e.id; return }
            if event.clickCount == 2, e.kind == .image { model.replaceImage(); return }
            // Was auf einer Fläche liegt, bewegt sich mit
            var starts = [e.id: CGPoint(x: e.x, y: e.y)]
            if e.kind != .text, e.kind != .icon, let i = s.elements.firstIndex(where: { $0.id == e.id }) {
                for child in s.elements[(i + 1)...] where e.rect.insetBy(dx: -0.5, dy: -0.5).contains(child.rect) {
                    starts[child.id] = CGPoint(x: child.x, y: child.y)
                }
            }
            drag = .element(e.id, screen: s.id, starts: starts)
        } else {
            model.selection = Selection(screen: s.id)
            drag = .screen(s.id, CGPoint(x: s.x, y: s.y))
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if case .none = drag { return }
        if case .pan = drag {
            model.offset.x += event.deltaX; model.offset.y += event.deltaY
            NSCursor.closedHand.set()
            return
        }
        if !moved {
            guard hypot(p.x - dragStart.x, p.y - dragStart.y) > 3 else { return }
            moved = true
            model.pushUndo()
        }
        let dx = (p.x - dragStart.x) / model.scale, dy = (p.y - dragStart.y) / model.scale
        switch drag {
        case .screen(let id, let start):
            model.updateScreen(id) { $0.x = (start.x + dx).rounded(); $0.y = (start.y + dy).rounded() }
        case .element(let id, let sid, let starts):
            moveElements(id, sid, starts, dx, dy)
        case .resize(let id, let sid, let corner, let start):
            resize(id, sid, corner, start, dx, dy, keepRatio: event.modifierFlags.contains(.shift))
        default: break
        }
    }

    private func moveElements(_ id: UUID, _ sid: UUID, _ starts: [UUID: CGPoint], _ dx: CGFloat, _ dy: CGFloat) {
        guard let s = model.page?.screens.first(where: { $0.id == sid }), let e = s.elements.first(where: { $0.id == id }),
              let start = starts[id] else { return }
        var shift = CGPoint(x: dx.rounded(), y: dy.rounded())
        // Rastet in der Mitte des Screens ein
        let center = start.x + shift.x + e.w / 2, middle = s.size.width / 2
        guideX = nil
        if abs(center - middle) * model.scale < 5 {
            shift.x += middle - center
            guideX = model.offset.x + (s.x + middle) * model.scale
        }
        model.updateScreen(sid) { screen in
            for i in screen.elements.indices {
                if let from = starts[screen.elements[i].id] {
                    screen.elements[i].x = from.x + shift.x
                    screen.elements[i].y = from.y + shift.y
                }
            }
        }
    }

    private func resize(_ id: UUID, _ sid: UUID, _ corner: Int, _ start: CGRect, _ dx: CGFloat, _ dy: CGFloat, keepRatio: Bool) {
        let left = corner == 0 || corner == 2, top = corner < 2, smallest: CGFloat = 8
        var w = max(smallest, start.width + (left ? -dx : dx)).rounded()
        var h = max(smallest, start.height + (top ? -dy : dy)).rounded()
        model.updateElement(id, in: sid) { e in
            if e.kind == .icon || keepRatio {
                let factor = max(w / start.width, h / start.height)
                w = start.width * factor; h = start.height * factor
            }
            e.w = w; e.h = h
            e.fitText()
            e.x = left ? start.maxX - e.w : start.minX
            e.y = top && e.kind != .text ? start.maxY - e.h : start.minY
        }
    }

    override func mouseUp(with event: NSEvent) {
        drag = .none
        guideX = nil
        needsDisplay = true
        NSCursor.arrow.set()
    }

    override func rightMouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        endEditing()
        guard let s = screen(at: p) else { model.openSlash(at: p); return }
        let w = world(p)
        let hit = s.elements.last { $0.rect.contains(CGPoint(x: w.x - s.x, y: w.y - s.y)) }
        model.selection = Selection(screen: s.id, element: hit?.id)
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector) {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
        }
        add("Duplizieren", #selector(menuDuplicate))
        if hit != nil { add("Nach vorn", #selector(menuForward)); add("Nach hinten", #selector(menuBackward)) }
        menu.addItem(.separator())
        add("Löschen", #selector(menuDelete))
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
    @objc private func menuDuplicate() { model.duplicateSelection() }
    @objc private func menuForward() { model.reorder(1) }
    @objc private func menuBackward() { model.reorder(-1) }
    @objc private func menuDelete() { model.deleteSelection() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseMoved(with event: NSEvent) {
        let id = screen(at: convert(event.locationInWindow, from: nil))?.id
        if model.hoveredScreen != id { model.hoveredScreen = id }
    }

    // MARK: Trackpad und Mausrad

    override func scrollWheel(with event: NSEvent) {
        if event.modifierFlags.contains(.command) {
            model.zoom(to: model.scale * (1 + event.scrollingDeltaY * 0.01), around: convert(event.locationInWindow, from: nil))
        } else {
            let factor: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 10
            model.offset.x += event.scrollingDeltaX * factor
            model.offset.y += event.scrollingDeltaY * factor
        }
    }

    override func magnify(with event: NSEvent) {
        model.zoom(to: model.scale * (1 + event.magnification), around: convert(event.locationInWindow, from: nil))
    }

    // MARK: Tastatur

    override func keyDown(with event: NSEvent) {
        let step: Double = event.modifierFlags.contains(.shift) ? 10 : 1
        if event.characters == "/" { model.openSlash(); return }
        switch event.keyCode {
        case 49: spaceDown = true; NSCursor.openHand.set() // Leertaste
        case 51, 117: model.deleteSelection()
        case 53: model.selection = Selection() // Escape
        case 36: if model.selectedElement?.kind == .text { model.editingText = model.selection.element } // Enter
        case 123: model.nudge(-step, 0)
        case 124: model.nudge(step, 0)
        case 125: model.nudge(0, step)
        case 126: model.nudge(0, -step)
        default: super.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        if event.keyCode == 49 { spaceDown = false; NSCursor.arrow.set() }
    }

    // MARK: Text direkt auf dem Screen bearbeiten

    private func syncEditor() {
        guard model.previewing == nil, let id = model.editingText, let s = model.selectedScreen,
              let e = s.elements.first(where: { $0.id == id }) else {
            removeEditor(); return
        }
        let r = viewRect(e.rect.offsetBy(dx: s.x, dy: s.y))
        let isNew = editorID != id
        let view = isNew ? NSTextView() : editor!
        if isNew {
            removeEditor()
            view.isRichText = false; view.drawsBackground = false; view.delegate = self
            view.textContainerInset = .zero
            view.textContainer?.lineFragmentPadding = 0
            view.isVerticallyResizable = false
            view.allowsUndo = true
            view.string = e.text
            addSubview(view)
            editor = view; editorID = id
            model.pushUndo()
        }
        view.frame = r
        let paragraph = NSMutableParagraphStyle()
        let line = e.fontSize * TextLayout.lineHeight * model.scale
        paragraph.minimumLineHeight = line; paragraph.maximumLineHeight = line
        paragraph.alignment = e.align == .left ? .left : e.align == .center ? .center : .right
        let font = TextLayout.font(size: e.fontSize * model.scale, weight: e.weight) as NSFont
        let color = NSColor(cgColor: Hex.cgColor(e.color)) ?? .black
        view.insertionPointColor = color
        view.defaultParagraphStyle = paragraph
        view.typingAttributes = [.font: font, .foregroundColor: color, .paragraphStyle: paragraph]
        view.textStorage?.setAttributes(view.typingAttributes, range: NSRange(location: 0, length: (view.string as NSString).length))
        if isNew {
            window?.makeFirstResponder(view)
            view.selectAll(nil)
        }
    }

    func textDidChange(_ notification: Notification) {
        guard let editor, let id = editorID, let s = model.selection.screen else { return }
        model.updateElement(id, in: s) { $0.text = editor.string; $0.name = String(editor.string.prefix(30)); $0.fitText() }
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(cancelOperation(_:)) { endEditing(); return true }
        return false
    }

    private func endEditing() {
        guard let id = model.editingText else { return }
        model.editingText = nil
        // Leere Texte wären unsichtbar und bleiben nicht liegen
        if let s = model.selection.screen, model.page?.screens.first(where: { $0.id == s })?.elements.first(where: { $0.id == id })?.text.isEmpty == true {
            model.updateScreen(s) { $0.elements.removeAll { $0.id == id } }
            model.selection.element = nil
        }
        removeEditor()
        window?.makeFirstResponder(self)
    }

    private func removeEditor() {
        guard let old = editor else { return }
        editor = nil; editorID = nil
        old.delegate = nil
        old.removeFromSuperview()
        if window?.firstResponder === window || window?.firstResponder == nil { window?.makeFirstResponder(self) }
    }
}

/// Kamera-Aussparung des Handys. Sie gehört zum Rahmen und wird nicht exportiert.
func drawCutout(_ d: Device, _ c: CGContext) {
    c.setFillColor(CGColor(gray: 0, alpha: 1))
    let r = d.cutout.height / 2
    let rect = d.cutout.minY == 0 ? d.cutout.insetBy(dx: 0, dy: -r).offsetBy(dx: 0, dy: -r) : d.cutout
    c.addPath(CGPath(roundedRect: rect, cornerWidth: min(r, 18), cornerHeight: min(r, 18), transform: nil))
    c.fillPath()
}
