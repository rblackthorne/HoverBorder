// HoverBorder Redux — A macOS utility that highlights the window beneath your hovered mouse cursor with a customizable border and glow, including windows in the background. HoverBorder is an experimental approach to improving window visibility and navigation on the Mac. attempts to mimic the mouse-hover border effect on windows found in some Linux window managers, like Omarchy.
// Complete re-write from 0.9, now different bugs, including: custom color picker does not work, Glow is supposed to be more like an adjustable dropshadow on the outside of a window, border draws over dock inappropriately, borders draw around Stage Manager previews, border is not sticky enough and drifts when windows are moved quickly.

import Cocoa

// MARK: - Configuration

enum Config {
    static var borderWidth: CGFloat = 3.0
    static var borderColor: NSColor = .systemBlue
    static var cornerRadius: CGFloat = 8.0
    static var pollInterval: TimeInterval = 0.05
    static var opacity: Double = 1.0
    static var useGlow: Bool = false
    static var glowSize: CGFloat = 20.0
}

// MARK: - Border / Glow Drawing View

final class BorderView: NSView {
    var color: NSColor = .systemBlue
    var width: CGFloat = 3.0
    var radius: CGFloat = 8.0
    var opacity: Double = 1.0
    var useGlow: Bool = false
    var glowSize: CGFloat = 20.0
    var targetRect: NSRect = .zero
    var occluders: [NSRect] = []

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        if useGlow {
            drawGlowShadow(ctx: ctx)
        } else {
            drawBorder(ctx: ctx)
        }
    }

    private func drawBorder(ctx: CGContext) {
        var clipPath = CGPath(rect: targetRect, transform: nil)
        for occluder in occluders {
            clipPath = clipPath.subtracting(CGPath(rect: occluder, transform: nil))
        }

        ctx.saveGState()
        ctx.addPath(clipPath)
        ctx.clip()

        let inset = width / 2.0
        let rect = targetRect.insetBy(dx: inset, dy: inset)
        let borderPath = CGPath(
            roundedRect: rect,
            cornerWidth: radius,
            cornerHeight: radius,
            transform: nil
        )
        ctx.setStrokeColor(color.withAlphaComponent(opacity).cgColor)
        ctx.setLineWidth(width)
        ctx.addPath(borderPath)
        ctx.strokePath()

        ctx.restoreGState()
    }

    private func drawGlowShadow(ctx: CGContext) {
        let glowExtent = glowSize
        let outerRect = targetRect.insetBy(dx: -glowExtent, dy: -glowExtent)

        var clipPath = CGPath(rect: outerRect, transform: nil)
        let windowPath = CGPath(
            roundedRect: targetRect,
            cornerWidth: radius,
            cornerHeight: radius,
            transform: nil
        )
        clipPath = clipPath.subtracting(windowPath)
        for occluder in occluders {
            clipPath = clipPath.subtracting(CGPath(rect: occluder, transform: nil))
        }

        ctx.saveGState()
        ctx.addPath(clipPath)
        ctx.clip()

        let passes = 28
        for i in stride(from: passes - 1, through: 0, by: -1) {
            let t = CGFloat(i) / CGFloat(passes - 1)
            let expand = (1.0 - t) * glowExtent
            let alpha = pow(1.0 - t, 1.8) * opacity * 0.65
            guard alpha > 0.004 else { continue }

            let expandedRect = targetRect.insetBy(dx: -expand, dy: -expand)
            let expandedRadius = radius + expand * 0.4
            let expandedPath = CGPath(
                roundedRect: expandedRect,
                cornerWidth: expandedRadius,
                cornerHeight: expandedRadius,
                transform: nil
            )

            ctx.setFillColor(color.withAlphaComponent(alpha).cgColor)
            ctx.addPath(expandedPath)
            ctx.fillPath()
        }

        ctx.restoreGState()
    }
}

// MARK: - Overlay Panel

final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - Color Dot Button

final class ColorDotButton: NSButton {
    var dotColor: NSColor = .blue {
        didSet { needsDisplay = true }
    }
    var isSelectedDot: Bool = false {
        didSet { needsDisplay = true }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        title = ""
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        let d: CGFloat = 20
        let rect = NSRect(x: (bounds.width - d) / 2, y: (bounds.height - d) / 2, width: d, height: d)

        let path = NSBezierPath(ovalIn: rect)
        dotColor.setFill()
        path.fill()

        if isSelectedDot {
            let ringRect = rect.insetBy(dx: -2, dy: -2)
            let ring = NSBezierPath(ovalIn: ringRect)
            NSColor.labelColor.setStroke()
            ring.lineWidth = 2
            ring.stroke()
        }
    }
}

// MARK: - Preferences Popover Content

final class PreferencesView: NSView {
    var colorDots: [ColorDotButton] = []
    let customColorButton = NSButton()
    let widthSlider = NSSlider()
    let widthLabel = NSTextField(labelWithString: "3 pt")
    let radiusSlider = NSSlider()
    let radiusLabel = NSTextField(labelWithString: "8 pt")
    let opacitySlider = NSSlider()
    let opacityLabel = NSTextField(labelWithString: "100%")
    let styleSegment = NSSegmentedControl()
    let glowSlider = NSSlider()
    let glowLabel = NSTextField(labelWithString: "20 pt")

    weak var delegate: AppDelegate?
    private var colorPanel: NSColorPanel!

    private let presetColors: [(String, NSColor)] = [
        ("Blue", .systemBlue),
        ("White", .white),
        ("Light Grey", NSColor(white: 0.75, alpha: 1.0)),
        ("Dark Grey", NSColor(white: 0.3, alpha: 1.0)),
        ("Red", .systemRed),
    ]

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        let w: CGFloat = 260
        var y: CGFloat = 340

        // --- Color ---
        addSubview(sectionLabel("Color", y: y))
        y -= 28

        let dotSize: CGFloat = 28
        var dotX: CGFloat = 20
        for (name, color) in presetColors {
            let dot = ColorDotButton(frame: NSRect(x: dotX, y: y, width: dotSize, height: dotSize))
            dot.dotColor = color
            dot.isSelectedDot = (color == Config.borderColor)
            dot.target = self
            dot.action = #selector(colorDotClicked(_:))
            dot.toolTip = name
            addSubview(dot)
            colorDots.append(dot)
            dotX += dotSize + 4
        }

        customColorButton.frame = NSRect(x: dotX + 4, y: y, width: 56, height: dotSize)
        customColorButton.title = "Custom"
        customColorButton.bezelStyle = .rounded
        customColorButton.font = .systemFont(ofSize: 11)
        customColorButton.target = self
        customColorButton.action = #selector(customColorClicked)
        addSubview(customColorButton)
        y -= 38

        // --- Border Width ---
        addSubview(sectionLabel("Border Width", y: y))
        y -= 24

        widthSlider.frame = NSRect(x: 20, y: y, width: w - 100, height: 20)
        widthSlider.minValue = 1
        widthSlider.maxValue = 12
        widthSlider.doubleValue = Config.borderWidth
        widthSlider.target = self
        widthSlider.action = #selector(widthChanged(_:))
        addSubview(widthSlider)

        widthLabel.frame = NSRect(x: w - 60, y: y, width: 40, height: 18)
        widthLabel.alignment = .right
        addSubview(widthLabel)
        y -= 32

        // --- Corner Radius ---
        addSubview(sectionLabel("Corner Radius", y: y))
        y -= 24

        radiusSlider.frame = NSRect(x: 20, y: y, width: w - 100, height: 20)
        radiusSlider.minValue = 0
        radiusSlider.maxValue = 24
        radiusSlider.doubleValue = Config.cornerRadius
        radiusSlider.target = self
        radiusSlider.action = #selector(radiusChanged(_:))
        addSubview(radiusSlider)

        radiusLabel.frame = NSRect(x: w - 60, y: y, width: 40, height: 18)
        radiusLabel.alignment = .right
        addSubview(radiusLabel)
        y -= 32

        // --- Opacity ---
        addSubview(sectionLabel("Opacity", y: y))
        y -= 24

        opacitySlider.frame = NSRect(x: 20, y: y, width: w - 100, height: 20)
        opacitySlider.minValue = 0
        opacitySlider.maxValue = 1
        opacitySlider.doubleValue = Config.opacity
        opacitySlider.target = self
        opacitySlider.action = #selector(opacityChanged(_:))
        addSubview(opacitySlider)

        opacityLabel.frame = NSRect(x: w - 60, y: y, width: 40, height: 18)
        opacityLabel.alignment = .right
        addSubview(opacityLabel)
        y -= 36

        // --- Style ---
        addSubview(sectionLabel("Style", y: y))
        y -= 28

        styleSegment.segmentCount = 2
        styleSegment.setLabel("Border", forSegment: 0)
        styleSegment.setLabel("Glow", forSegment: 1)
        styleSegment.trackingMode = .selectOne
        styleSegment.selectedSegment = Config.useGlow ? 1 : 0
        styleSegment.frame = NSRect(x: 20, y: y, width: 160, height: 24)
        styleSegment.target = self
        styleSegment.action = #selector(styleChanged(_:))
        addSubview(styleSegment)
        y -= 32

        // --- Glow Size ---
        addSubview(sectionLabel("Glow Size", y: y))
        y -= 24

        glowSlider.frame = NSRect(x: 20, y: y, width: w - 100, height: 20)
        glowSlider.minValue = 4
        glowSlider.maxValue = 48
        glowSlider.doubleValue = Config.glowSize
        glowSlider.isEnabled = Config.useGlow
        glowSlider.target = self
        glowSlider.action = #selector(glowChanged(_:))
        addSubview(glowSlider)

        glowLabel.frame = NSRect(x: w - 60, y: y, width: 40, height: 18)
        glowLabel.alignment = .right
        glowLabel.isEnabled = Config.useGlow
        addSubview(glowLabel)

        // Color panel for "Custom"
        colorPanel = NSColorPanel.shared
        colorPanel.isContinuous = true
        colorPanel.showsAlpha = true
        colorPanel.setTarget(self)
        colorPanel.setAction(#selector(colorPanelChanged(_:)))
    }

    private func sectionLabel(_ text: String, y: CGFloat) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 11, weight: .medium)
        label.textColor = .secondaryLabelColor
        label.frame = NSRect(x: 20, y: y, width: 200, height: 16)
        return label
    }

    // MARK: Actions

    @objc private func colorDotClicked(_ sender: ColorDotButton) {
        Config.borderColor = sender.dotColor
        for dot in colorDots {
            dot.isSelectedDot = (dot === sender)
        }
        customColorButton.title = "Custom"
        delegate?.applySettings()
    }

    @objc private func customColorClicked() {
        colorPanel.color = Config.borderColor
        colorPanel.orderFront(nil)
    }

    @objc private func colorPanelChanged(_ sender: NSColorPanel) {
        Config.borderColor = sender.color
        for dot in colorDots { dot.isSelectedDot = false }
        customColorButton.title = "Custom"
        delegate?.applySettings()
    }

    @objc private func widthChanged(_ sender: NSSlider) {
        Config.borderWidth = sender.doubleValue
        widthLabel.stringValue = "\(Int(Config.borderWidth)) pt"
        delegate?.applySettings()
    }

    @objc private func radiusChanged(_ sender: NSSlider) {
        Config.cornerRadius = sender.doubleValue
        radiusLabel.stringValue = "\(Int(Config.cornerRadius)) pt"
        delegate?.applySettings()
    }

    @objc private func opacityChanged(_ sender: NSSlider) {
        Config.opacity = sender.doubleValue
        opacityLabel.stringValue = "\(Int(Config.opacity * 100))%"
        delegate?.applySettings()
    }

    @objc private func styleChanged(_ sender: NSSegmentedControl) {
        Config.useGlow = (sender.selectedSegment == 1)
        glowSlider.isEnabled = Config.useGlow
        glowLabel.isEnabled = Config.useGlow
        delegate?.applySettings()
    }

    @objc private func glowChanged(_ sender: NSSlider) {
        Config.glowSize = sender.doubleValue
        glowLabel.stringValue = "\(Int(Config.glowSize)) pt"
        delegate?.applySettings()
    }
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {

    private var panel: OverlayPanel!
    private var borderView: BorderView!
    private var timer: Timer?
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var prefsView: PreferencesView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupOverlay()
        setupPopover()
        startPolling()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.dashed", accessibilityDescription: "HoverBorder")
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)
    }

    private func setupOverlay() {
        let screenFrame = NSScreen.screens.reduce(NSRect.zero) { $0.union($1.frame) }

        panel = OverlayPanel(
            contentRect: screenFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        borderView = BorderView(frame: screenFrame)
        applySettings()
        borderView.isHidden = true
        panel.contentView = borderView

        panel.orderFrontRegardless()
    }

    private func setupPopover() {
        prefsView = PreferencesView(frame: NSRect(x: 0, y: 0, width: 260, height: 380))
        prefsView.delegate = self

        popover = NSPopover()
        let vc = NSViewController()
        vc.view = prefsView
        popover.contentViewController = vc
        popover.behavior = .transient
        popover.animates = true
    }

    private func startPolling() {
        timer = Timer.scheduledTimer(withTimeInterval: Config.pollInterval, repeats: true) { [weak self] _ in
            self?.updateBorder()
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    func applySettings() {
        borderView.color = Config.borderColor
        borderView.width = Config.borderWidth
        borderView.radius = Config.cornerRadius
        borderView.opacity = Config.opacity
        borderView.useGlow = Config.useGlow
        borderView.glowSize = Config.glowSize
        borderView.needsDisplay = true
    }

    private func updateBorder() {
        let mouse = NSEvent.mouseLocation
        let info = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] ?? []

        let ourPID = ProcessInfo.processInfo.processIdentifier
        let primaryHeight = NSScreen.screens[0].frame.height

        var targetRect: NSRect?
        var occluders: [NSRect] = []
        var targetIndex: Int?

        for (i, entry) in info.enumerated() {
            guard let pid = entry[kCGWindowOwnerPID as String] as? Int, pid != ourPID else { continue }
            guard let layer = entry[kCGWindowLayer as String] as? Int, layer == 0 else { continue }
            guard let boundsDict = entry[kCGWindowBounds as String] as? [String: Any] else { continue }
            guard let x = boundsDict["X"] as? Double,
                  let y = boundsDict["Y"] as? Double,
                  let w = boundsDict["Width"] as? Double,
                  let h = boundsDict["Height"] as? Double else { continue }

            let nsRect = NSRect(x: x, y: primaryHeight - y - h, width: w, height: h)
            if nsRect.contains(mouse) {
                targetRect = nsRect
                targetIndex = i
                break
            }
        }

        if let tRect = targetRect, let tIdx = targetIndex {
            for i in 0..<tIdx {
                let entry = info[i]
                guard let pid = entry[kCGWindowOwnerPID as String] as? Int, pid != ourPID else { continue }
                guard let layer = entry[kCGWindowLayer as String] as? Int, layer == 0 else { continue }
                guard let boundsDict = entry[kCGWindowBounds as String] as? [String: Any] else { continue }
                guard let x = boundsDict["X"] as? Double,
                      let y = boundsDict["Y"] as? Double,
                      let w = boundsDict["Width"] as? Double,
                      let h = boundsDict["Height"] as? Double else { continue }

                let nsRect = NSRect(x: x, y: primaryHeight - y - h, width: w, height: h)
                if tRect.intersects(nsRect) {
                    occluders.append(nsRect)
                }
            }
        }

        if let tRect = targetRect {
            borderView.isHidden = false
            borderView.targetRect = tRect
            borderView.occluders = occluders
            borderView.needsDisplay = true
        } else {
            borderView.isHidden = true
        }
    }
}

// MARK: - Entry point

@main
enum HoverBorderMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
