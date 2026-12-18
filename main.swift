// QuadTerminal — app mínimo para macOS que posiciona as janelas do terminal em
// quadrantes. Nunca fecha, mata ou minimiza nada: só move e redimensiona.
//
// Modos:
//   (sem argumentos)  ícone na barra de menus: clique = organizar (Auto)
//   --arrange [1-4]   organiza direto e imprime o resultado (para testes)
//   --list            lista as janelas detectadas
//   --check           mostra o status da permissão de Acessibilidade

import Cocoa
import ApplicationServices

// MARK: - Apps de terminal reconhecidos

let terminalBundleIDs: Set<String> = [
    "com.googlecode.iterm2",
    "com.apple.Terminal",
    "dev.warp.Warp-Stable",
    "dev.warp.Warp",
    "io.alacritty",
    "net.kovidgoyal.kitty",
    "com.github.wez.wezterm",
    "co.zeit.hyper",
    "com.mitchellh.ghostty",
    "org.tabby",
    "com.termius.mac",
]

// MARK: - Acessibilidade (AX)

@inline(__always) func axValue(_ v: CFTypeRef) -> AXValue { unsafeBitCast(v, to: AXValue.self) }

func axAttr(_ el: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    let err = AXUIElementCopyAttributeValue(el, name as CFString, &value)
    return err == .success ? value : nil
}

func axString(_ el: AXUIElement, _ name: String) -> String? {
    axAttr(el, name) as? String
}

func axBool(_ el: AXUIElement, _ name: String) -> Bool? {
    (axAttr(el, name) as? NSNumber)?.boolValue
}

func axFrame(_ el: AXUIElement) -> CGRect? {
    guard let pv = axAttr(el, kAXPositionAttribute), let sv = axAttr(el, kAXSizeAttribute) else { return nil }
    var p = CGPoint.zero
    var s = CGSize.zero
    guard AXValueGetValue(axValue(pv), .cgPoint, &p),
          AXValueGetValue(axValue(sv), .cgSize, &s) else { return nil }
    return CGRect(origin: p, size: s)
}

func axSetFrame(_ el: AXUIElement, _ rect: CGRect) {
    var size = rect.size
    var pos = rect.origin
    // tamanho → posição → tamanho → posição: evita que o macOS "prenda" a janela
    if let v = AXValueCreate(.cgSize, &size) { AXUIElementSetAttributeValue(el, kAXSizeAttribute as CFString, v) }
    if let v = AXValueCreate(.cgPoint, &pos) { AXUIElementSetAttributeValue(el, kAXPositionAttribute as CFString, v) }
    if let v = AXValueCreate(.cgSize, &size) { AXUIElementSetAttributeValue(el, kAXSizeAttribute as CFString, v) }
    if let v = AXValueCreate(.cgPoint, &pos) { AXUIElementSetAttributeValue(el, kAXPositionAttribute as CFString, v) }
}

func accessibilityTrusted(prompt: Bool) -> Bool {
    if prompt {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }
    return AXIsProcessTrusted()
}

// MARK: - Janelas do terminal

struct TermWindow {
    let appName: String
    let element: AXUIElement
    let title: String
    var frame: CGRect
}

func terminalWindows() -> [TermWindow] {
    var found: [TermWindow] = []
    for app in NSWorkspace.shared.runningApplications {
        guard let bid = app.bundleIdentifier, terminalBundleIDs.contains(bid), !app.isTerminated else { continue }
        let appEl = AXUIElementCreateApplication(app.processIdentifier)
        guard let list = axAttr(appEl, kAXWindowsAttribute) as? [AXUIElement] else { continue }
        for win in list {
            guard axString(win, kAXSubroleAttribute) == kAXStandardWindowSubrole else { continue }
            if axBool(win, kAXMinimizedAttribute) == true { continue }
            if axBool(win, "AXFullScreen") == true { continue }
            guard let frame = axFrame(win) else { continue }
            found.append(TermWindow(appName: app.localizedName ?? "terminal",
                                    element: win,
                                    title: axString(win, kAXTitleAttribute) ?? "",
                                    frame: frame))
        }
    }
    // ordem estável: de cima para baixo, da esquerda para a direita
    found.sort {
        if $0.frame.minY != $1.frame.minY { return $0.frame.minY < $1.frame.minY }
        if $0.frame.minX != $1.frame.minX { return $0.frame.minX < $1.frame.minX }
        if $0.appName != $1.appName { return $0.appName < $1.appName }
        return $0.title < $1.title
    }
    return found
}

// MARK: - Layout

/// Retângulos em coordenadas AX (origem no canto superior esquerdo).
func layoutRects(count n: Int, in area: CGRect) -> [CGRect] {
    guard n > 0 else { return [] }
    let x = area.minX, y = area.minY, w = area.width, h = area.height
    let cx = x + (w / 2).rounded(.down)
    let cy = y + (h / 2).rounded(.down)

    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: x, y: y, width: w, height: h)
    }

    switch n {
    case 1:
        return [r(x, y, w, h)]
    case 2:
        return [r(x, y, cx - x, h), r(cx, y, x + w - cx, h)]
    case 3:
        return [
            r(x, y, cx - x, h),
            r(cx, y, x + w - cx, cy - y),
            r(cx, cy, x + w - cx, y + h - cy),
        ]
    case 4:
        return [
            r(x, y, cx - x, cy - y),
            r(cx, y, x + w - cx, cy - y),
            r(x, cy, cx - x, y + h - cy),
            r(cx, cy, x + w - cx, y + h - cy),
        ]
    default:
        let cols = Int(ceil(Double(n).squareRoot()))
        let rows = Int(ceil(Double(n) / Double(cols)))
        var rects: [CGRect] = []
        let cellW = w / CGFloat(cols)
        let cellH = h / CGFloat(rows)
        for i in 0..<n {
            let col = i % cols
            let row = i / cols
            let left = (x + CGFloat(col) * cellW).rounded()
            let top = (y + CGFloat(row) * cellH).rounded()
            let right = (x + CGFloat(col + 1) * cellW).rounded()
            let bottom = (y + CGFloat(row + 1) * cellH).rounded()
            rects.append(CGRect(x: left, y: top, width: right - left, height: bottom - top))
        }
        return rects
    }
}

/// Área útil das telas, em coordenadas AX (topo = 0).
func axScreens() -> [CGRect] {
    let screens = NSScreen.screens
    guard let main = screens.first else { return [] }
    let mainHeight = main.frame.height // origem do Cocoa fica no canto inferior esquerdo da tela principal
    return screens.map { screen in
        let vf = screen.visibleFrame
        return CGRect(x: vf.minX, y: mainHeight - vf.maxY, width: vf.width, height: vf.height)
    }
}

func areaForWindows(_ windows: [TermWindow]) -> CGRect {
    let areas = axScreens()
    guard let fallback = areas.first else { return CGRect(x: 0, y: 0, width: 1440, height: 900) }
    guard !windows.isEmpty else { return fallback }

    // escolhe a tela onde está a maioria das janelas
    var best = fallback
    var bestCount = -1
    for area in areas {
        let count = windows.filter { area.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }.count
        if count > bestCount {
            bestCount = count
            best = area
        }
    }
    return best
}

// MARK: - Ação principal

struct ArrangeResult {
    var moved: Int
    var total: Int
    var message: String
}

func arrange(requested: Int?) -> ArrangeResult {
    guard accessibilityTrusted(prompt: true) else {
        return ArrangeResult(moved: 0, total: 0,
                             message: "Sem permissão de Acessibilidade. Habilite o app em Ajustes do Sistema → Privacidade e Segurança → Acessibilidade.")
    }

    let windows = terminalWindows()
    guard !windows.isEmpty else {
        return ArrangeResult(moved: 0, total: 0, message: "Nenhuma janela de terminal encontrada.")
    }

    let total = windows.count
    let count = min(requested ?? total, total)
    let rects = layoutRects(count: count, in: areaForWindows(windows))

    var moved = 0
    for (index, rect) in rects.enumerated() {
        axSetFrame(windows[index].element, rect)
        moved += 1
    }

    return ArrangeResult(moved: moved, total: total,
                         message: "\(moved) de \(total) janela(s) posicionada(s).")
}

func describeWindows() -> String {
    let windows = terminalWindows()
    guard !windows.isEmpty else { return "Nenhuma janela de terminal encontrada." }
    var byApp: [String: Int] = [:]
    for w in windows { byApp[w.appName, default: 0] += 1 }
    let parts = byApp.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }
    return "Detectadas \(windows.count) janela(s) — " + parts.joined(separator: ", ")
}

// MARK: - CLI

let arguments = CommandLine.arguments

if arguments.contains("--check") {
    print(accessibilityTrusted(prompt: false) ? "acessibilidade: ok" : "acessibilidade: pendente")
    exit(0)
}

if arguments.contains("--list") {
    print(describeWindows())
    for w in terminalWindows() {
        print("  [\(w.appName)] \(w.title) @ \(Int(w.frame.minX)),\(Int(w.frame.minY)) \(Int(w.frame.width))x\(Int(w.frame.height))")
    }
    exit(0)
}

if arguments.contains("--arrange") {
    var requested: Int? = nil
    if let idx = arguments.firstIndex(of: "--arrange"), idx + 1 < arguments.count,
       let n = Int(arguments[idx + 1]), (1...64).contains(n) {
        requested = n
    }
    let result = arrange(requested: requested)
    print(result.message)
    exit(result.moved > 0 ? 0 : 1)
}

// MARK: - App (barra de menus)
//
// Clique esquerdo  → organiza as janelas no modo Auto.
// Clique direito (ou ⌃/⌥ + clique) → menu com status, permissão e Sair.

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let idleSymbol = "rectangle.split.2x2"
    private var resetWork: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let button = item.button else { return }
        setSymbol(idleSymbol)
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.toolTip = "Quad Terminal — clique para organizar (Auto)"

        if !accessibilityTrusted(prompt: false) {
            _ = accessibilityTrusted(prompt: true) // registra o app na lista de Acessibilidade
        }
    }

    private func setSymbol(_ name: String) {
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Quad Terminal")
        image?.isTemplate = true
        item.button?.image = image
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.control) == true
            || event?.modifierFlags.contains(.option) == true
        if wantsMenu { showMenu() } else { arrangeAuto() }
    }

    private func arrangeAuto() {
        let result = arrange(requested: nil)
        item.button?.toolTip = result.message
        flash(result.moved > 0 ? "checkmark" : "exclamationmark.triangle")
    }

    /// Troca o ícone por um instante para dar retorno visual.
    private func flash(_ symbol: String) {
        resetWork?.cancel()
        setSymbol(symbol)
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.setSymbol(self.idleSymbol)
        }
        resetWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    private func showMenu() {
        let menu = NSMenu()

        let info = NSMenuItem(title: describeWindows(), action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)

        let perm = NSMenuItem(title: accessibilityTrusted(prompt: false)
                                ? "Acessibilidade: ok"
                                : "Acessibilidade: pendente",
                              action: nil, keyEquivalent: "")
        perm.isEnabled = false
        menu.addItem(perm)
        menu.addItem(.separator())

        let organize = NSMenuItem(title: "Organizar (Auto)", action: #selector(menuArrange), keyEquivalent: "")
        organize.target = self
        menu.addItem(organize)

        let settings = NSMenuItem(title: "Permissão de Acessibilidade…",
                                  action: #selector(openAccessibilitySettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Sair", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        // abre o menu só desta vez; o clique esquerdo continua organizando
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    @objc private func menuArrange() { arrangeAuto() }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // sem Dock, só na barra de menus
app.run()
