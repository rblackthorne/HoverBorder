// HoverBorder Redux
//
// A macOS utility that highlights the window beneath your hovered mouse cursor with a customizable border, glow, or shadow, including windows in the background. 
// HoverBorder is an experimental approach to improving window visibility and navigation on the Mac.
// Highlights the window beneath the mouse cursor without activating it. 
// But, conflicts with some focus apps like FocusBlur and does not render at all if those are running concurrently.
// And custom color picker is not working still.
//
// Features:
// - Border, Glow, and Shadow highlighting
// - Foreground-window occlusion clipping
// - Native macOS custom color selection
// - Context-sensitive preferences
// - Adjustable border, glow, and shadow properties
//
// Default corner radius: 14 pt

import Cocoa
import CoreGraphics


// MARK: - Configuration

enum Config {

    static var borderWidth: CGFloat = 3.0
    static var borderColor: NSColor = .systemBlue
    static var cornerRadius: CGFloat = 14.0

    static let pollInterval: TimeInterval = 1.0 / 60.0

    static var opacity: Double = 1.0

    // 0 = Border
    // 1 = Glow
    // 2 = Shadow

    static var style: Int = 0

    static var glowSize: CGFloat = 20.0

    static var shadowSize: CGFloat = 16.0
    static var shadowIntensity: Double = 0.35
}


// MARK: - Border Drawing View

final class BorderView: NSView {

    var color: NSColor = .systemBlue
    var width: CGFloat = 3.0
    var radius: CGFloat = 14.0
    var opacity: Double = 1.0

    var style: Int = 0

    var glowSize: CGFloat = 20.0

    var shadowSize: CGFloat = 16.0
    var shadowIntensity: Double = 0.35

    var targetRect: NSRect = .zero

    var occlusionRects: [NSRect] = []

    override var isFlipped: Bool {
        false
    }

    override func draw(_ dirtyRect: NSRect) {

        guard let ctx = NSGraphicsContext.current?.cgContext else {
            return
        }

        guard !targetRect.isEmpty else {
            return
        }

        ctx.saveGState()

        applyOcclusionClipping(ctx: ctx)

        switch style {

        case 1:
            drawGlow(ctx: ctx)

        case 2:
            drawDropShadow(ctx: ctx)

        default:
            drawBorder(ctx: ctx)
        }

        ctx.restoreGState()
    }


    // MARK: Foreground Occlusion

    private func applyOcclusionClipping(ctx: CGContext) {

        for occluder in occlusionRects {

            let intersection = bounds.intersection(occluder)

            guard !intersection.isNull,
                  !intersection.isEmpty else {
                continue
            }

            let path = CGMutablePath()

            path.addRect(bounds)
            path.addRect(intersection)

            ctx.addPath(path)
            ctx.clip(using: .evenOdd)
        }
    }


    // MARK: Exterior Clipping

    private func applyExteriorClipping(
        ctx: CGContext,
        outerRect: NSRect
    ) {

        let path = CGMutablePath()

        path.addRect(outerRect)

        path.addRoundedRect(
            in: targetRect,
            cornerWidth: radius,
            cornerHeight: radius
        )

        ctx.addPath(path)
        ctx.clip(using: .evenOdd)
    }


    // MARK: Border

    private func drawBorder(ctx: CGContext) {

        let inset = width / 2.0

        let rect = targetRect.insetBy(
            dx: inset,
            dy: inset
        )

        let path = CGPath(
            roundedRect: rect,
            cornerWidth: max(0, radius - inset),
            cornerHeight: max(0, radius - inset),
            transform: nil
        )

        ctx.saveGState()

        ctx.setStrokeColor(
            color.withAlphaComponent(opacity).cgColor
        )

        ctx.setLineWidth(width)

        ctx.addPath(path)
        ctx.strokePath()

        ctx.restoreGState()
    }


    // MARK: Glow

    private func drawGlow(ctx: CGContext) {

        let extent = glowSize

        let outerRect = targetRect.insetBy(
            dx: -extent,
            dy: -extent
        )

        ctx.saveGState()

        applyExteriorClipping(
            ctx: ctx,
            outerRect: outerRect
        )

        let passes = 48

        for i in 0..<passes {

            let t = CGFloat(i) / CGFloat(passes - 1)

            let expansion = extent * (1.0 - t)

            let alpha = pow(
                t,
                1.8
            ) * opacity * 0.30

            if alpha < 0.002 {
                continue
            }

            let rect = targetRect.insetBy(
                dx: -expansion,
                dy: -expansion
            )

            let path = CGPath(
                roundedRect: rect,
                cornerWidth: radius + expansion * 0.45,
                cornerHeight: radius + expansion * 0.45,
                transform: nil
            )

            ctx.setStrokeColor(
                color.withAlphaComponent(alpha).cgColor
            )

            ctx.setLineWidth(
                max(1.0, extent / 12.0)
            )

            ctx.addPath(path)
            ctx.strokePath()
        }

        ctx.restoreGState()
    }


    // MARK: Drop Shadow

    private func drawDropShadow(ctx: CGContext) {

        let extent = shadowSize

        let offsetY = extent * 0.15

        let outerRect = targetRect.insetBy(
            dx: -extent * 1.5,
            dy: -extent * 1.5 - offsetY
        )

        ctx.saveGState()

        applyExteriorClipping(
            ctx: ctx,
            outerRect: outerRect
        )

        let passes = 36

        for i in 0..<passes {

            let t = CGFloat(i) / CGFloat(passes - 1)

            let expansion = extent * t

            let alpha = pow(
                1.0 - t,
                2.0
            ) * shadowIntensity * opacity * 0.12

            if alpha < 0.002 {
                continue
            }

            let rect = targetRect.offsetBy(
                dx: 0,
                dy: -offsetY
            ).insetBy(
                dx: -expansion,
                dy: -expansion
            )

            let path = CGPath(
                roundedRect: rect,
                cornerWidth: radius + expansion,
                cornerHeight: radius + expansion,
                transform: nil
            )

            ctx.setStrokeColor(
                NSColor.black.withAlphaComponent(alpha).cgColor
            )

            ctx.setLineWidth(
                max(1.0, extent / 9.0)
            )

            ctx.addPath(path)
            ctx.strokePath()
        }

        ctx.restoreGState()
    }
}


// MARK: - Overlay Panel

final class OverlayPanel: NSPanel {

    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }
}


// MARK: - Color Dot Button

final class ColorDotButton: NSButton {

    var dotColor: NSColor = .blue {
        didSet {
            needsDisplay = true
        }
    }

    var isSelectedDot = false {
        didSet {
            needsDisplay = true
        }
    }

    override init(frame frameRect: NSRect) {

        super.init(frame: frameRect)

        isBordered = false
        title = ""

        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError()
    }

    override func draw(_ dirtyRect: NSRect) {

        let diameter: CGFloat = 20

        let rect = NSRect(
            x: (bounds.width - diameter) / 2,
            y: (bounds.height - diameter) / 2,
            width: diameter,
            height: diameter
        )

        let path = NSBezierPath(ovalIn: rect)

        dotColor.setFill()
        path.fill()

        if isSelectedDot {

            let ringRect = rect.insetBy(
                dx: -2,
                dy: -2
            )

            let ring = NSBezierPath(ovalIn: ringRect)

            NSColor.labelColor.setStroke()

            ring.lineWidth = 2
            ring.stroke()
        }
    }
}


// MARK: - Preferences

final class PreferencesView: NSView {

    weak var delegate: AppDelegate?

    private var colorDots: [ColorDotButton] = []

    private let customColorButton = NSButton()

    private let styleSegment = NSSegmentedControl()

    private let widthSlider = NSSlider()
    private let radiusSlider = NSSlider()
    private let opacitySlider = NSSlider()

    private let glowSlider = NSSlider()

    private let shadowSizeSlider = NSSlider()
    private let shadowIntensitySlider = NSSlider()

    private let widthValue = NSTextField(labelWithString: "")
    private let radiusValue = NSTextField(labelWithString: "")
    private let opacityValue = NSTextField(labelWithString: "")

    private let glowValue = NSTextField(labelWithString: "")

    private let shadowSizeValue = NSTextField(labelWithString: "")
    private let shadowIntensityValue = NSTextField(labelWithString: "")

    private let contentStack = NSStackView()

    private let borderSettingsStack = NSStackView()
    private let glowSettingsStack = NSStackView()
    private let shadowSettingsStack = NSStackView()

    private let presetColors: [(String, NSColor)] = [

        ("Blue", .systemBlue),
        ("White", .white),
        ("Light Grey", NSColor(white: 0.75, alpha: 1)),
        ("Dark Grey", NSColor(white: 0.3, alpha: 1)),
        ("Red", .systemRed)

    ]


    override init(frame frameRect: NSRect) {

        super.init(frame: frameRect)

        setup()
    }

    required init?(coder: NSCoder) {
        fatalError()
    }


    // MARK: Setup

    private func setup() {

        wantsLayer = true

        contentStack.orientation = .vertical
        contentStack.alignment = .leading
        contentStack.distribution = .fill
        contentStack.spacing = 12

        contentStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(contentStack)

        NSLayoutConstraint.activate([

            contentStack.topAnchor.constraint(
                equalTo: topAnchor,
                constant: 20
            ),

            contentStack.leadingAnchor.constraint(
                equalTo: leadingAnchor,
                constant: 20
            ),

            contentStack.trailingAnchor.constraint(
                equalTo: trailingAnchor,
                constant: -20
            )

        ])


        // COLOR

        addSectionTitle("Color")

        let colorRow = NSStackView()

        colorRow.orientation = .horizontal
        colorRow.alignment = .centerY
        colorRow.spacing = 9

        for (name, color) in presetColors {

            let dot = ColorDotButton(
                frame: NSRect(
                    x: 0,
                    y: 0,
                    width: 28,
                    height: 28
                )
            )

            dot.dotColor = color

            dot.isSelectedDot = color.isEqual(
                Config.borderColor
            )

            dot.toolTip = name

            dot.target = self
            dot.action = #selector(colorDotClicked(_:))

            colorDots.append(dot)

            dot.widthAnchor.constraint(
                equalToConstant: 28
            ).isActive = true

            dot.heightAnchor.constraint(
                equalToConstant: 28
            ).isActive = true

            colorRow.addArrangedSubview(dot)
        }


        // Custom color button.
        // Opens the shared macOS color panel directly.

        customColorButton.title = ""

        customColorButton.image = NSImage(
            systemSymbolName: "paintpalette",
            accessibilityDescription: "Choose Custom Color"
        )

        customColorButton.imagePosition = .imageOnly
        customColorButton.bezelStyle = .rounded
        customColorButton.isBordered = true

        customColorButton.toolTip = "Choose a custom color"

        customColorButton.target = self
        customColorButton.action = #selector(
            openCustomColorPicker
        )

        customColorButton.widthAnchor.constraint(
            equalToConstant: 28
        ).isActive = true

        customColorButton.heightAnchor.constraint(
            equalToConstant: 28
        ).isActive = true

        colorRow.addArrangedSubview(customColorButton)

        contentStack.addArrangedSubview(colorRow)


        addSeparator()


        // STYLE

        addSectionTitle("Highlight Style")

        styleSegment.segmentCount = 3

        styleSegment.setLabel("Border", forSegment: 0)
        styleSegment.setLabel("Glow", forSegment: 1)
        styleSegment.setLabel("Shadow", forSegment: 2)

        styleSegment.selectedSegment = Config.style

        styleSegment.trackingMode = .selectOne

        styleSegment.target = self
        styleSegment.action = #selector(styleChanged(_:))

        styleSegment.widthAnchor.constraint(
            equalToConstant: 220
        ).isActive = true

        contentStack.addArrangedSubview(styleSegment)


        addSeparator()


        // BORDER SETTINGS

        addSectionTitle("Border Settings")

        configureSlider(
            widthSlider,
            value: widthValue,
            min: 1,
            max: 12,
            initial: Config.borderWidth,
            action: #selector(widthChanged(_:))
        )

        borderSettingsStack.addArrangedSubview(
            makeSliderRow(
                title: "Width",
                slider: widthSlider,
                value: widthValue
            )
        )


        configureSlider(
            radiusSlider,
            value: radiusValue,
            min: 0,
            max: 24,
            initial: Config.cornerRadius,
            action: #selector(radiusChanged(_:))
        )

        borderSettingsStack.addArrangedSubview(
            makeSliderRow(
                title: "Corner Radius",
                slider: radiusSlider,
                value: radiusValue
            )
        )


        // GLOW SETTINGS

        configureSlider(
            glowSlider,
            value: glowValue,
            min: 4,
            max: 48,
            initial: Config.glowSize,
            action: #selector(glowChanged(_:))
        )

        glowSettingsStack.addArrangedSubview(
            makeSliderRow(
                title: "Glow Size",
                slider: glowSlider,
                value: glowValue
            )
        )


        // SHADOW SETTINGS

        configureSlider(
            shadowSizeSlider,
            value: shadowSizeValue,
            min: 4,
            max: 48,
            initial: Config.shadowSize,
            action: #selector(shadowSizeChanged(_:))
        )

        shadowSettingsStack.addArrangedSubview(
            makeSliderRow(
                title: "Shadow Size",
                slider: shadowSizeSlider,
                value: shadowSizeValue
            )
        )


        configureSlider(
            shadowIntensitySlider,
            value: shadowIntensityValue,
            min: 0,
            max: 1,
            initial: Config.shadowIntensity,
            action: #selector(shadowIntensityChanged(_:))
        )

        shadowSettingsStack.addArrangedSubview(
            makeSliderRow(
                title: "Intensity",
                slider: shadowIntensitySlider,
                value: shadowIntensityValue
            )
        )


        // OPACITY APPLIES TO ALL THREE STYLES.

        configureSlider(
            opacitySlider,
            value: opacityValue,
            min: 0,
            max: 1,
            initial: Config.opacity,
            action: #selector(opacityChanged(_:))
        )


        // Configure the settings stacks.

        for stack in [
            borderSettingsStack,
            glowSettingsStack,
            shadowSettingsStack
        ] {

            stack.orientation = .vertical
            stack.alignment = .leading
            stack.spacing = 10
        }


        contentStack.addArrangedSubview(borderSettingsStack)
        contentStack.addArrangedSubview(glowSettingsStack)
        contentStack.addArrangedSubview(shadowSettingsStack)


        // Opacity

        contentStack.addArrangedSubview(
            makeSliderRow(
                title: "Opacity",
                slider: opacitySlider,
                value: opacityValue
            )
        )


        addSeparator()


        // QUIT

        let quitButton = NSButton(
            title: "Quit HoverBorder",
            target: NSApp,
            action: #selector(NSApplication.terminate(_:))
        )

        quitButton.bezelStyle = .rounded

        quitButton.widthAnchor.constraint(
            equalToConstant: 220
        ).isActive = true

        contentStack.addArrangedSubview(quitButton)


        updateStyleControls()
    }


    // MARK: Layout Helpers

    private func addSectionTitle(_ title: String) {

        let label = NSTextField(labelWithString: title)

        label.font = .systemFont(
            ofSize: 11,
            weight: .semibold
        )

        label.textColor = .secondaryLabelColor

        contentStack.addArrangedSubview(label)
    }


    private func addSeparator() {

        let separator = NSBox()

        separator.boxType = .separator

        separator.widthAnchor.constraint(
            equalToConstant: 220
        ).isActive = true

        contentStack.addArrangedSubview(separator)
    }


    private func makeSliderRow(
        title: String,
        slider: NSSlider,
        value: NSTextField
    ) -> NSStackView {

        let container = NSStackView()

        container.orientation = .vertical
        container.alignment = .leading
        container.spacing = 3

        let header = NSStackView()

        header.orientation = .horizontal
        header.distribution = .equalSpacing
        header.alignment = .centerY

        let label = NSTextField(labelWithString: title)

        label.font = .systemFont(ofSize: 12)

        value.font = .monospacedDigitSystemFont(
            ofSize: 11,
            weight: .regular
        )

        value.textColor = .secondaryLabelColor

        value.alignment = .right

        header.addArrangedSubview(label)
        header.addArrangedSubview(value)

        container.addArrangedSubview(header)
        container.addArrangedSubview(slider)

        slider.widthAnchor.constraint(
            equalToConstant: 220
        ).isActive = true

        return container
    }


    private func configureSlider(
        _ slider: NSSlider,
        value: NSTextField,
        min: Double,
        max: Double,
        initial: Double,
        action: Selector
    ) {

        slider.minValue = min
        slider.maxValue = max
        slider.doubleValue = initial

        slider.target = self
        slider.action = action

        if slider === opacitySlider ||
            slider === shadowIntensitySlider {

            updateValueLabel(
                value,
                number: initial,
                percentage: true
            )

        } else {

            updateValueLabel(
                value,
                number: initial
            )
        }
    }


    private func updateValueLabel(
        _ label: NSTextField,
        number: Double,
        percentage: Bool = false
    ) {

        if percentage {

            label.stringValue =
                "\(Int(number * 100))%"

        } else {

            label.stringValue =
                "\(Int(number)) pt"
        }
    }


    // MARK: Context-Sensitive Settings

    private func updateStyleControls() {

        borderSettingsStack.isHidden = Config.style != 0

        glowSettingsStack.isHidden = Config.style != 1

        shadowSettingsStack.isHidden = Config.style != 2

        needsLayout = true
    }


    // MARK: Color Selection

    @objc private func colorDotClicked(
        _ sender: ColorDotButton
    ) {

        Config.borderColor = sender.dotColor

        updateColorDots()

        delegate?.applySettings()
    }


    // Opens the native macOS color panel explicitly.

    @objc private func openCustomColorPicker() {

        let colorPanel = NSColorPanel.shared

        colorPanel.setTarget(self)

        colorPanel.setAction(
            #selector(customColorChanged(_:))
        )

        colorPanel.isContinuous = true
        colorPanel.showsAlpha = false

        colorPanel.color = Config.borderColor

        colorPanel.title = "HoverBorder Color"

        colorPanel.orderFrontRegardless()
        colorPanel.makeKey()
    }


    // Receives live color changes from NSColorPanel.

    @objc private func customColorChanged(
        _ sender: NSColorPanel
    ) {

        Config.borderColor = sender.color

        updateColorDots()

        delegate?.applySettings()
    }


    private func updateColorDots() {

        for dot in colorDots {

            dot.isSelectedDot = dot.dotColor.isEqual(
                Config.borderColor
            )
        }
    }


    // MARK: Style

    @objc private func styleChanged(
        _ sender: NSSegmentedControl
    ) {

        Config.style = sender.selectedSegment

        updateStyleControls()

        delegate?.applySettings()
    }


    // MARK: Border Width

    @objc private func widthChanged(_ sender: NSSlider) {

        Config.borderWidth = sender.doubleValue

        updateValueLabel(
            widthValue,
            number: Config.borderWidth
        )

        delegate?.applySettings()
    }


    // MARK: Corner Radius

    @objc private func radiusChanged(_ sender: NSSlider) {

        Config.cornerRadius = sender.doubleValue

        updateValueLabel(
            radiusValue,
            number: Config.cornerRadius
        )

        delegate?.applySettings()
    }


    // MARK: Opacity

    @objc private func opacityChanged(_ sender: NSSlider) {

        Config.opacity = sender.doubleValue

        updateValueLabel(
            opacityValue,
            number: Config.opacity,
            percentage: true
        )

        delegate?.applySettings()
    }


    // MARK: Glow

    @objc private func glowChanged(_ sender: NSSlider) {

        Config.glowSize = sender.doubleValue

        updateValueLabel(
            glowValue,
            number: Config.glowSize
        )

        delegate?.applySettings()
    }


    // MARK: Shadow

    @objc private func shadowSizeChanged(_ sender: NSSlider) {

        Config.shadowSize = sender.doubleValue

        updateValueLabel(
            shadowSizeValue,
            number: Config.shadowSize
        )

        delegate?.applySettings()
    }


    @objc private func shadowIntensityChanged(
        _ sender: NSSlider
    ) {

        Config.shadowIntensity = sender.doubleValue

        updateValueLabel(
            shadowIntensityValue,
            number: Config.shadowIntensity,
            percentage: true
        )

        delegate?.applySettings()
    }
}


// MARK: - App Delegate

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var panel: OverlayPanel!
    private var borderView: BorderView!

    private var timer: Timer?

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!

    private var prefsView: PreferencesView!

    private var screenFrame: NSRect = .zero

    private var isPopoverOpen = false

    private var lastTargetWindowID: Int = 0


    // Processes that should never be highlighted.

    private let excludedOwners: Set<String> = [

        "Dock",
        "WindowServer",
        "SystemUIServer",
        "ControlCenter",
        "Notification Center",

        "QuickLookUIService",
        "com.apple.quicklook.ThumbnailsAgent",

        "WindowManager",
        "StageManager"

    ]


    // MARK: Launch

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {

        setupStatusItem()

        setupOverlay()

        setupPopover()

        startPolling()
    }


    // MARK: Status Item

    private func setupStatusItem() {

        statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        statusItem.button?.image = NSImage(
            systemSymbolName: "rectangle.dashed",
            accessibilityDescription: "HoverBorder"
        )

        statusItem.button?.target = self

        statusItem.button?.action = #selector(togglePopover)
    }


    // MARK: Overlay

    private func setupOverlay() {

        screenFrame = NSScreen.screens.reduce(
            NSRect.zero
        ) {
            $0.union($1.frame)
        }

        panel = OverlayPanel(
            contentRect: screenFrame,
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        panel.level = .normal

        panel.isOpaque = false
        panel.backgroundColor = .clear

        panel.ignoresMouseEvents = true

        panel.hasShadow = false

        panel.hidesOnDeactivate = false

        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary
        ]

        borderView = BorderView(
            frame: NSRect(
                origin: .zero,
                size: screenFrame.size
            )
        )

        applySettings()

        borderView.isHidden = true

        panel.contentView = borderView
    }


    // MARK: Preferences

    private func setupPopover() {

        prefsView = PreferencesView(
            frame: NSRect(
                x: 0,
                y: 0,
                width: 260,
                height: 460
            )
        )

        prefsView.delegate = self

        popover = NSPopover()

        let controller = NSViewController()

        controller.view = prefsView

        controller.preferredContentSize = NSSize(
            width: 260,
            height: 460
        )

        popover.contentViewController = controller

        // Transient restores normal click-away dismissal.

        popover.behavior = .transient

        popover.animates = true

        popover.delegate = self
    }


    @objc private func togglePopover() {

        guard let button = statusItem.button else {
            return
        }

        if popover.isShown {

            popover.performClose(nil)

        } else {

            popover.show(
                relativeTo: button.bounds,
                of: button,
                preferredEdge: .minY
            )
        }
    }


    // MARK: Polling

    private func startPolling() {

        let pollingTimer = Timer(
            timeInterval: Config.pollInterval,
            repeats: true
        ) { [weak self] _ in

            self?.updateBorder()
        }

        timer = pollingTimer

        RunLoop.main.add(
            pollingTimer,
            forMode: .common
        )
    }


    // MARK: Settings

    func applySettings() {

        guard borderView != nil else {
            return
        }

        borderView.color = Config.borderColor

        borderView.width = Config.borderWidth

        borderView.radius = Config.cornerRadius

        borderView.opacity = Config.opacity

        borderView.style = Config.style

        borderView.glowSize = Config.glowSize

        borderView.shadowSize = Config.shadowSize

        borderView.shadowIntensity = Config.shadowIntensity

        borderView.needsDisplay = true
    }


    // MARK: Window Detection

    private func updateBorder() {

        if isPopoverOpen {

            hideBorder()

            return
        }

        let mouse = NSEvent.mouseLocation

        let info = CGWindowListCopyWindowInfo(
            [
                .optionOnScreenOnly,
                .excludeDesktopElements
            ],
            kCGNullWindowID
        ) as? [[String: Any]] ?? []

        let ourPID = ProcessInfo.processInfo.processIdentifier

        // Convert CGWindow top-left coordinates into AppKit
        // bottom-left coordinates.

        let primaryHeight =
            NSScreen.screens.first(where: {
                $0.frame.origin == .zero
            })?.frame.height
            ?? NSScreen.screens.first?.frame.height
            ?? 0


        var targetWindowID: Int?
        var targetRect: NSRect?

        var foregroundRects: [NSRect] = []


        // CGWindowListCopyWindowInfo returns windows
        // in front-to-back order.

        for entry in info {

            guard let pid = entry[
                kCGWindowOwnerPID as String
            ] as? Int else {
                continue
            }

            // Ignore our own overlay and preferences.

            if pid == ourPID {
                continue
            }


            guard let bounds = entry[
                kCGWindowBounds as String
            ] as? [String: Any] else {
                continue
            }

            guard

                let x = bounds["X"] as? Double,

                let y = bounds["Y"] as? Double,

                let w = bounds["Width"] as? Double,

                let h = bounds["Height"] as? Double

            else {
                continue
            }


            let rect = NSRect(
                x: x,
                y: primaryHeight - y - h,
                width: w,
                height: h
            )


            guard !rect.isEmpty else {
                continue
            }


            let containsMouse = rect.contains(mouse)


            // The first window beneath the mouse determines
            // whether an application window can be highlighted.

            if containsMouse {

                let ownerName = entry[
                    kCGWindowOwnerName as String
                ] as? String ?? ""

                let layer = entry[
                    kCGWindowLayer as String
                ] as? Int ?? -1

                guard layer == 0,
                      !excludedOwners.contains(ownerName) else {

                    hideBorder()
                    return
                }


                guard let windowNumber = entry[
                    kCGWindowNumber as String
                ] as? Int,
                windowNumber > 0 else {

                    hideBorder()
                    return
                }


                targetWindowID = windowNumber

                targetRect = rect

                break
            }


            // Every window before the target is treated as
            // an occluder.

            foregroundRects.append(rect)
        }


        guard let target = targetRect,
              let targetID = targetWindowID else {

            hideBorder()
            return
        }


        // Convert the target rectangle into overlay coordinates.

        let localTarget = target.offsetBy(
            dx: -screenFrame.origin.x,
            dy: -screenFrame.origin.y
        )

        borderView.targetRect = localTarget


        // Convert foreground windows into overlay coordinates.

        borderView.occlusionRects = foregroundRects.map { rect in

            rect.offsetBy(
                dx: -screenFrame.origin.x,
                dy: -screenFrame.origin.y
            )
        }


        borderView.isHidden = false

        borderView.needsDisplay = true


        // Place the overlay immediately above the target window.
        // Explicit clipping also prevents drawing over foreground
        // windows if the compositor's stacking order changes.

        panel.order(
            .above,
            relativeTo: targetID
        )

        lastTargetWindowID = targetID
    }


    // MARK: Hide Border

    private func hideBorder() {

        borderView.isHidden = true

        borderView.occlusionRects = []

        if panel.isVisible {
            panel.orderOut(nil)
        }

        lastTargetWindowID = 0
    }
}


// MARK: - Popover Delegate

extension AppDelegate: NSPopoverDelegate {

    func popoverWillShow(_ notification: Notification) {

        isPopoverOpen = true

        hideBorder()
    }


    func popoverDidClose(_ notification: Notification) {

        isPopoverOpen = false
    }
}


// MARK: - Entry Point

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
