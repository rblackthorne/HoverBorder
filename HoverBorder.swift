// HoverBorder: A border will draw around whatever window on your Mac that your mouse is hovering over. This app is attempting to mimic the window mouse over behavior of certain Linux window managers, like what is used in Omarchy, which draw a border around whatever window, foreground or background, that the mouse is hovering over.
// Known issues/bugs include:
// - border mysteriously seperates from window when a window is too close to the top of the screen in MacOS 27.2.1
// - border also separates from the window when moved quickly, does not stay adhered as it should.
// - Glow does not blend a light effect as a light/glow effect should

import SwiftUI
import AppKit
import CoreGraphics
import Combine

// MARK: - App

@main
struct HoverBorderApp: App {

    @StateObject private var settings = HoverBorderSettings()

    var body: some Scene {
        WindowGroup {
            HoverBorderView()
                .environmentObject(settings)
                .frame(width: 430, height: 560)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 430, height: 560)
    }
}

// MARK: - Settings

final class HoverBorderSettings: ObservableObject {

    @Published var borderColor: Color = .blue
    @Published var opacity: Double = 0.90
    @Published var thickness: Double = 3.0
    @Published var glowAmount: Double = 18.0

    @Published var style: BorderStyle = .glow

    enum BorderStyle: String, CaseIterable, Identifiable {

        case line = "Line"
        case glow = "Soft Glow"

        var id: String {
            rawValue
        }
    }
}

// MARK: - Main UI

struct HoverBorderView: View {

    @EnvironmentObject private var settings: HoverBorderSettings

    var body: some View {

        VStack(spacing: 0) {

            header

            ScrollView {

                VStack(alignment: .leading, spacing: 22) {

                    styleSection

                    appearanceSection

                    behaviorSection
                }
                .padding(22)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {

            HoverBorderController.shared.configure(
                settings: settings
            )

            HoverBorderController.shared.start()
        }
        .onDisappear {

            HoverBorderController.shared.stop()
        }
    }

    private var header: some View {

        HStack(spacing: 12) {

            Image(systemName: "macwindow")
                .font(.system(size: 25, weight: .medium))
                .foregroundStyle(.tint)

            VStack(alignment: .leading, spacing: 3) {

                Text("HoverBorder")
                    .font(.system(size: 20, weight: .semibold))

                Text("Highlight the window beneath your pointer")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .background(.regularMaterial)
    }

    private var styleSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("STYLE")

            Picker("Border style", selection: $settings.style) {

                ForEach(HoverBorderSettings.BorderStyle.allCases) { style in

                    Text(style.rawValue)
                        .tag(style)
                }
            }
            .pickerStyle(.segmented)

            preview
                .frame(height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var preview: some View {

        ZStack {

            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor))

            VStack(spacing: 8) {

                HStack {

                    Circle()
                        .fill(.red.opacity(0.8))
                        .frame(width: 8, height: 8)

                    Circle()
                        .fill(.yellow.opacity(0.8))
                        .frame(width: 8, height: 8)

                    Circle()
                        .fill(.green.opacity(0.8))
                        .frame(width: 8, height: 8)

                    Spacer()

                    Text("Example Window")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)

                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)

                Spacer()

                RoundedRectangle(cornerRadius: 4)
                    .fill(.secondary.opacity(0.12))
                    .frame(height: 18)
                    .padding(.horizontal, 12)

                RoundedRectangle(cornerRadius: 4)
                    .fill(.secondary.opacity(0.08))
                    .frame(height: 10)
                    .padding(.horizontal, 12)

                Spacer()
            }

            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    settings.borderColor.opacity(settings.opacity),
                    lineWidth: settings.thickness
                )
                .shadow(
                    color: settings.style == .glow
                        ? settings.borderColor.opacity(settings.opacity)
                        : .clear,
                    radius: settings.style == .glow
                        ? settings.glowAmount
                        : 0
                )
                .padding(2)
        }
    }

    private var appearanceSection: some View {

        VStack(alignment: .leading, spacing: 16) {

            sectionTitle("APPEARANCE")

            ColorPicker(
                "Border color",
                selection: $settings.borderColor
            )
            .font(.system(size: 13))

            valueSlider(
                title: "Opacity",
                value: $settings.opacity,
                range: 0.10...1.0,
                valueText: "\(Int(settings.opacity * 100))%"
            )

            valueSlider(
                title: "Thickness",
                value: $settings.thickness,
                range: 1...8,
                valueText: String(
                    format: "%.1f pt",
                    settings.thickness
                )
            )

            if settings.style == .glow {

                valueSlider(
                    title: "Glow",
                    value: $settings.glowAmount,
                    range: 4...40,
                    valueText: "\(Int(settings.glowAmount)) pt"
                )
            }
        }
    }

    private var behaviorSection: some View {

        VStack(alignment: .leading, spacing: 10) {

            sectionTitle("BEHAVIOR")

            Text("The border follows the window beneath your pointer, including exposed background windows.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            Text("Foreground windows naturally cover the border of background windows.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    private func sectionTitle(_ title: String) -> some View {

        Text(title)
            .font(.system(size: 10, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(.secondary)
    }

    private func valueSlider(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        valueText: String
    ) -> some View {

        VStack(spacing: 6) {

            HStack {

                Text(title)
                    .font(.system(size: 13))

                Spacer()

                Text(valueText)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Slider(
                value: value,
                in: range
            )
        }
    }
}

// MARK: - Window Information

struct HoveredWindow {

    let windowID: CGWindowID
    let bounds: CGRect
}

// MARK: - Window Finder

final class WindowFinder {

    func windowUnderMouse() -> HoveredWindow? {

        guard let event = CGEvent(source: nil) else {
            return nil
        }

        let mouseLocation = event.location

        guard let windowList = CGWindowListCopyWindowInfo(
            .optionOnScreenOnly,
            kCGNullWindowID
        ) as? [[String: Any]] else {

            return nil
        }

        let overlayID = HoverBorderController.shared.overlayWindowID

        // The window list is ordered from front to back.
        for window in windowList {

            guard
                let number = window[kCGWindowNumber as String] as? NSNumber,
                let ownerPID = window[kCGWindowOwnerPID as String] as? NSNumber,
                let boundsDictionary = window[kCGWindowBounds as String] as? NSDictionary,
                let bounds = CGRect(dictionaryRepresentation: boundsDictionary)
            else {
                continue
            }

            let windowID = CGWindowID(number.uint32Value)
            let pid = ownerPID.int32Value

            // Ignore our own border overlay.
            if windowID == overlayID {
                continue
            }

            guard pid > 0, pid != 1 else {
                continue
            }

            let layer = window[kCGWindowLayer as String] as? Int ?? 0

            // Only normal application windows.
            guard layer == 0 else {
                continue
            }

            let alpha = window[kCGWindowAlpha as String] as? CGFloat ?? 1

            guard alpha > 0.05 else {
                continue
            }

            guard bounds.width > 40,
                  bounds.height > 30,
                  bounds.width < 10000,
                  bounds.height < 10000 else {
                continue
            }

            // Ignore desktop-sized windows.
            if coversAlmostEntireScreen(bounds) {
                continue
            }

            // The first eligible window containing the mouse
            // is the topmost window beneath the pointer.
            if bounds.contains(mouseLocation) {

                return HoveredWindow(
                    windowID: windowID,
                    bounds: bounds
                )
            }
        }

        return nil
    }

    private func coversAlmostEntireScreen(
        _ window: CGRect
    ) -> Bool {

        for screen in NSScreen.screens {

            guard let displayID = displayID(for: screen) else {
                continue
            }

            let displayBounds = CGDisplayBounds(displayID)

            let intersection = window.intersection(displayBounds)

            guard !intersection.isNull else {
                continue
            }

            let screenArea =
                displayBounds.width * displayBounds.height

            let intersectionArea =
                intersection.width * intersection.height

            if screenArea > 0 &&
                intersectionArea / screenArea >= 0.92 {

                return true
            }
        }

        return false
    }

    private func displayID(
        for screen: NSScreen
    ) -> CGDirectDisplayID? {

        guard let number = screen.deviceDescription[
            NSDeviceDescriptionKey("NSScreenNumber")
        ] as? NSNumber else {

            return nil
        }

        return CGDirectDisplayID(number.uint32Value)
    }
}

// MARK: - Coordinate Conversion

enum ScreenCoordinateConverter {

    static func appKitRect(
        from quartzRect: CGRect
    ) -> CGRect? {

        for screen in NSScreen.screens {

            guard let displayID = displayID(for: screen) else {
                continue
            }

            let displayBounds = CGDisplayBounds(displayID)

            guard quartzRect.intersects(displayBounds) else {
                continue
            }

            return CGRect(
                x: screen.frame.minX
                    + quartzRect.minX
                    - displayBounds.minX,

                y: screen.frame.maxY
                    - (quartzRect.maxY - displayBounds.minY),

                width: quartzRect.width,
                height: quartzRect.height
            )
        }

        return nil
    }

    private static func displayID(
        for screen: NSScreen
    ) -> CGDirectDisplayID? {

        guard let number = screen.deviceDescription[
            NSDeviceDescriptionKey("NSScreenNumber")
        ] as? NSNumber else {

            return nil
        }

        return CGDirectDisplayID(number.uint32Value)
    }
}

// MARK: - Overlay Panel

final class BorderOverlay: NSPanel {

    private let drawingView = BorderDrawingView()

    var overlayWindowID: CGWindowID {
        CGWindowID(windowNumber)
    }

    init() {

        super.init(
            contentRect: .zero,
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false

        ignoresMouseEvents = true
        acceptsMouseMovedEvents = false

        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]

        // Critical correction:
        // Use the normal window level, not statusBar level.
        //
        // The overlay will be explicitly ordered relative
        // to the hovered window.
        level = .normal

        hidesOnDeactivate = false

        contentView = drawingView
    }

    func update(
        targetFrame: CGRect,
        targetWindowID: CGWindowID,
        color: NSColor,
        opacity: CGFloat,
        thickness: CGFloat,
        glow: CGFloat,
        style: HoverBorderSettings.BorderStyle
    ) {

        let padding: CGFloat = max(
            4,
            glow * 1.5
        )

        let overlayFrame = targetFrame.insetBy(
            dx: -padding,
            dy: -padding
        )

        setFrame(
            overlayFrame,
            display: true
        )

        drawingView.frame = CGRect(
            origin: .zero,
            size: overlayFrame.size
        )

        drawingView.targetFrame = CGRect(
            x: padding,
            y: padding,
            width: targetFrame.width,
            height: targetFrame.height
        )

        drawingView.borderColor = color
        drawingView.opacity = opacity
        drawingView.thickness = thickness
        drawingView.glowAmount = glow
        drawingView.style = style

        drawingView.needsDisplay = true

        // Critical correction:
        //
        // Place the overlay immediately above the hovered
        // window in the window server's stacking order.
        //
        // If the hovered window is a background window,
        // foreground windows remain above this overlay
        // and naturally hide the border where they overlap.
        //
        // If the hovered window is the foreground window,
        // the overlay is placed above it and the border
        // becomes visible.
        order(
            .above,
            relativeTo: Int(targetWindowID)
        )
    }

    func hideBorder() {
        orderOut(nil)
    }
}

// MARK: - Border Drawing

final class BorderDrawingView: NSView {

    var targetFrame = CGRect.zero

    var borderColor = NSColor.systemBlue

    var opacity: CGFloat = 0.9

    var thickness: CGFloat = 3

    var glowAmount: CGFloat = 18

    var style: HoverBorderSettings.BorderStyle = .glow

    override var isFlipped: Bool {
        true
    }

    override func draw(_ dirtyRect: NSRect) {

        super.draw(dirtyRect)

        guard let context = NSGraphicsContext.current?.cgContext else {
            return
        }

        let rect = targetFrame.insetBy(
            dx: thickness / 2,
            dy: thickness / 2
        )

        guard rect.width > 0,
              rect.height > 0 else {
            return
        }

        let path = CGPath(
            roundedRect: rect,
            cornerWidth: 8,
            cornerHeight: 8,
            transform: nil
        )

        let color = borderColor.withAlphaComponent(opacity)

        context.saveGState()

        context.setAllowsAntialiasing(true)
        context.setShouldAntialias(true)

        if style == .glow {

            context.setShadow(
                offset: .zero,
                blur: glowAmount,
                color: color.cgColor
            )
        }

        context.setStrokeColor(color.cgColor)

        context.setLineWidth(thickness)

        context.addPath(path)

        context.strokePath()

        context.restoreGState()
    }
}

// MARK: - Controller

final class HoverBorderController {

    static let shared = HoverBorderController()

    private let finder = WindowFinder()

    private var overlay: BorderOverlay?

    private var timer: Timer?

    private weak var settings: HoverBorderSettings?

    var overlayWindowID: CGWindowID {
        overlay?.overlayWindowID ?? 0
    }

    private init() {}

    func configure(settings: HoverBorderSettings) {
        self.settings = settings
    }

    func start() {

        guard timer == nil else {
            return
        }

        let panel = BorderOverlay()

        overlay = panel

        let timer = Timer(
            timeInterval: 0.05,
            repeats: true
        ) { [weak self] _ in

            self?.update()
        }

        RunLoop.main.add(
            timer,
            forMode: .common
        )

        self.timer = timer
    }

    func stop() {

        timer?.invalidate()

        timer = nil

        overlay?.hideBorder()

        overlay = nil
    }

    private func update() {

        guard let settings,
              let overlay else {
            return
        }

        guard let hoveredWindow = finder.windowUnderMouse() else {

            overlay.hideBorder()

            return
        }

        guard let appKitFrame =
            ScreenCoordinateConverter.appKitRect(
                from: hoveredWindow.bounds
            ) else {

            overlay.hideBorder()

            return
        }

        guard appKitFrame.width < 10000,
              appKitFrame.height < 10000 else {

            overlay.hideBorder()

            return
        }

        overlay.update(
            targetFrame: appKitFrame,
            targetWindowID: hoveredWindow.windowID,
            color: NSColor(settings.borderColor),
            opacity: settings.opacity,
            thickness: settings.thickness,
            glow: settings.glowAmount,
            style: settings.style
        )
    }
}
