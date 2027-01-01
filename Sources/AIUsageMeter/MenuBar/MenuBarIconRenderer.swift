import AppKit
import SwiftUI
import AIUsageMeterCore

@MainActor
enum MenuBarIconRenderer {

    /// The axis is permanent, even if a provider drops a window. A weekly-only
    /// cell has no segmented x-axis: its single waterline is not a full 5h quota.
    enum Meter: Equatable {
        case unavailable, exhausted
        case weekly(height: Double)
        case session(across: Double)
        case dual(across: Double, height: Double)

        init(five: Double?, week: Double?, live: Bool, exhausted: Bool) {
            func remaining(_ used: Double?) -> Double? {
                guard let used, used.isFinite, (0...100).contains(used) else { return nil }
                return (100 - used) / 100
            }
            if exhausted { self = .exhausted; return }
            guard live else { self = .unavailable; return }
            switch (remaining(five), remaining(week)) {
            case let (short?, long?): self = .dual(across: short, height: long)
            case let (short?, nil): self = .session(across: short)
            case let (nil, long?): self = .weekly(height: long)
            case (nil, nil): self = .unavailable
            }
        }

        var tag: String? {
            switch self {
            case .weekly: return "7d"
            case .session: return "5h"
            default: return nil
            }
        }
    }

    /// How far into its pulse a consuming cell is, 0…1.
    ///
    /// A soft double beat, wide enough to read at the 5 Hz the menu bar
    /// animates at — the old 12 Hz heartbeat redrew the whole icon a dozen
    /// times a second. Quantized to quarters, so most ticks — including the
    /// whole rest between beats — produce an identical frame the render gate
    /// skips.
    static func beat(for service: ServiceViewModel, at date: Date) -> Double {
        guard service.isConsuming, service.showsMeter else { return 0 }
        let remaining = [service.fiveHourUsage, service.sevenDayUsage]
            .compactMap { $0 }.map { max(0, 100 - $0) }.max().map { $0 / 100 } ?? 0
        // Less headroom, faster pulse — the cue the old heartbeat gave.
        let period = 1.2 + remaining * 1.2
        let offset: TimeInterval = service.config.serviceType == .codex ? 0.37 : 0
        let phase = (date.timeIntervalSinceReferenceDate + offset)
            .truncatingRemainder(dividingBy: period) / period
        let value: Double
        switch phase {
        case ..<0.25: value = sin(phase / 0.25 * .pi)
        case 0.35..<0.55: value = sin((phase - 0.35) / 0.20 * .pi) * 0.55
        default: value = 0
        }
        return (value * 4).rounded() / 4
    }

    static func render(appState: AppState, themeManager: ThemeManager, animationDate: Date = Date()) -> NSImage {
        // One cell per provider, not per account. With several logins per
        // provider the bar would otherwise grow without bound, so each cell
        // shows the plan in use — the headroom you are spending now. The panel
        // breaks every plan out individually.
        let services = ServiceType.allCases.compactMap { appState.menuBarRepresentative(for: $0) }
        guard !services.isEmpty else {
            // Show a placeholder icon when no services are enabled
            let img = NSImage(size: NSSize(width: 22, height: 22), flipped: false) { rect in
                NSColor.secondaryLabelColor.setFill()
                NSBezierPath(roundedRect: rect.insetBy(dx: 3, dy: 3), xRadius: 3, yRadius: 3).fill()
                return true
            }
            img.isTemplate = true
            return img
        }

        let serviceWidth: CGFloat = 38
        let spacing: CGFloat = 6
        let cellCount = services.count
        let totalWidth = CGFloat(cellCount) * serviceWidth + CGFloat(cellCount - 1) * spacing
        let height: CGFloat = 22

        let snapshot = services.map { service -> ServiceSnapshot in
            return ServiceSnapshot(
                brandColor: service.config.serviceType.brandColor.nsColor,
                serviceType: service.config.serviceType,
                meter: Meter(five: service.fiveHourUsage, week: service.sevenDayUsage,
                             live: service.showsMeter, exhausted: service.isQuotaExhausted),
                isConsuming: service.isConsuming && service.showsMeter,
                beat: beat(for: service, at: animationDate)
            )
        }

        let image = NSImage(size: NSSize(width: totalWidth, height: height), flipped: false) { _ in
            // `NSAppearance.current` is deprecated (macOS 12+); use the
            // drawing appearance active for this image draw pass instead.
            let dark: Bool = {
                switch NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) {
                case .darkAqua: return true
                default: return false
                }
            }()

            var x: CGFloat = 0
            for service in snapshot {
                drawMeter(at: x, service: service, dark: dark, width: serviceWidth, height: height)
                x += serviceWidth + spacing
            }
            return true
        }

        image.isTemplate = false
        return image
    }

    private struct ServiceSnapshot {
        let brandColor: NSColor
        let serviceType: ServiceType
        let meter: Meter
        let isConsuming: Bool
        let beat: Double
    }

    private static func drawMeter(
        at x: CGFloat,
        service: ServiceSnapshot,
        dark: Bool,
        width: CGFloat,
        height: CGFloat
    ) {
        let color = service.brandColor
        let labelColor = dark ? NSColor.white : NSColor.black
        let borderColor = dark ? NSColor.white.withAlphaComponent(0.55) : NSColor.black.withAlphaComponent(0.40)
        let emptyBarColor = dark ? NSColor.white.withAlphaComponent(0.10) : NSColor.black.withAlphaComponent(0.10)

        let meter = service.meter

        // While an agent is consuming, border and fill pulse with the beat.
        let beat = CGFloat(service.beat)
        let borderPulse: CGFloat = service.isConsuming ? (0.18 + beat * 0.30) : 0
        let activeBorderColor = borderColor.blended(withFraction: borderPulse, of: color) ?? borderColor
        let fillAlpha: CGFloat = service.isConsuming ? (0.86 + beat * 0.14) : 1.0

        let label: String
        switch service.serviceType {
        case .claude: label = "Claude"
        case .codex: label = "Codex"
        case .gemini: label = "Gemini"
        }

        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 8, weight: .medium),
            .foregroundColor: labelColor,
        ]

        let title = NSMutableAttributedString(string: label, attributes: labelAttrs)
        if let tag = meter.tag {
            title.append(NSAttributedString(string: " " + tag, attributes: [
                .font: NSFont.systemFont(ofSize: 7, weight: .semibold),
                .foregroundColor: labelColor.withAlphaComponent(0.78)
            ]))
        }
        title.draw(at: NSPoint(x: x + (width - title.size().width) / 2, y: height - 9))

        let barCount = 10
        let barAreaWidth = width - 4
        let barWidth: CGFloat = (barAreaWidth - CGFloat(barCount - 1) * 1) / CGFloat(barCount)
        let maxBarHeight: CGFloat = 10
        let barY: CGFloat = 2

        let frameRect = NSRect(x: x + 1, y: barY - 1, width: barAreaWidth + 2, height: maxBarHeight + 2)
        let framePath = NSBezierPath(roundedRect: frameRect, xRadius: 2, yRadius: 2)

        NSColor.black.withAlphaComponent(0.28).setFill()
        framePath.fill()

        activeBorderColor.setStroke()
        framePath.lineWidth = 0.75
        framePath.stroke()

        func level(_ fraction: Double) -> CGFloat {
            // Keep a positive sliver visible. A real zero has no colored pixels.
            fraction == 0 ? 0 : max(0.5, maxBarHeight * CGFloat(fraction))
        }
        let remaining: Double
        let barHeight: CGFloat
        switch meter {
        case .weekly(let height):
            // No session: no columns. The same fixed baseline and ten-point
            // vertical scale as the dual meter, regardless of provider.
            let track = NSRect(x: x + 2, y: barY, width: barAreaWidth, height: maxBarHeight)
            emptyBarColor.setFill()
            NSBezierPath(rect: track).fill()
            if height > 0 {
                color.withAlphaComponent(fillAlpha).setFill()
                NSBezierPath(rect: NSRect(x: track.minX, y: barY, width: track.width,
                                          height: level(height))).fill()
            }
            return
        case .dual(let across, let height):
            remaining = across
            barHeight = level(height)
        case .session(let across):
            remaining = across
            barHeight = maxBarHeight
        case .exhausted:
            remaining = 0
            barHeight = 0
        case .unavailable:
            // A hatched outline is neither a full balance nor an empty one.
            let stripes = NSBezierPath()
            for step in 0..<6 {
                let left = x + 3 + CGFloat(step) * 5.25
                stripes.move(to: NSPoint(x: left, y: barY + 1.5))
                stripes.line(to: NSPoint(x: left + 5, y: barY + maxBarHeight - 1.5))
            }
            labelColor.withAlphaComponent(dark ? 0.44 : 0.34).setStroke()
            stripes.lineWidth = 1
            stripes.stroke()
            return
        }
        for i in 0..<barCount {
            let barX = x + 2 + CGFloat(i) * (barWidth + 1)
            // Even the unfilled columns stop at the weekly level, as in the
            // original renderer. This keeps 7d readable when 5h reaches zero.
            let slot = NSRect(x: barX, y: barY, width: barWidth, height: barHeight)
            emptyBarColor.setFill()
            NSBezierPath(rect: slot).fill()
            let fraction = min(1, max(0, CGFloat(remaining) * CGFloat(barCount) - CGFloat(i)))
            guard fraction > 0, barHeight > 0 else { continue }
            let fill = NSRect(x: barX, y: barY, width: max(0.5, barWidth * fraction), height: barHeight)
            color.withAlphaComponent(fillAlpha).setFill()
            NSBezierPath(rect: fill).fill()
        }
    }

}

extension Color {
    var nsColor: NSColor { NSColor(self) }
}
