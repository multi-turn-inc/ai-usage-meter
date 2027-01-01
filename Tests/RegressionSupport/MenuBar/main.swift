import AppKit
import SwiftUI
import AIUsageMeterCore

struct ProviderAccount { let id: String }
extension ServiceType {
    var brandColor: Color { self == .claude ? Color(red: 217/255, green: 119/255, blue: 6/255) : Color(red: 107/255, green: 124/255, blue: 246/255) }
}

// These are intentionally small, deterministic stand-ins for the app model. The
// production renderer is compiled into this executable; no app state, keychain,
// credentials, network, or live sampling is used.
struct ServiceConfig {
    let id: UUID
    var serviceType: ServiceType
    var isEnabled: Bool
    var brandColor: Color { Color(nsColor: serviceType == .claude ? .systemOrange : .systemBlue) }
}

@MainActor final class ServiceViewModel {
    let id: UUID
    var config: ServiceConfig
    var usagePercentage: Double
    var fiveHourUsage: Double?
    var sevenDayUsage: Double?
    var showsMeter = true
    var isQuotaExhausted = false
    var isConsuming: Bool
    var account: ProviderAccount?
    init(_ type: ServiceType, usage: Double = 42, consuming: Bool = true) {
        id = UUID(); config = ServiceConfig(id: id, serviceType: type, isEnabled: true)
        usagePercentage = usage; fiveHourUsage = usage; sevenDayUsage = usage; isConsuming = consuming
    }
}

@MainActor final class AppState {
    var services: [ServiceViewModel] = []
    var menuBarNeedsRedraw = 0

    /// Mirrors the app: a pinned login wins, else the first enabled one.
    func menuBarRepresentative(for service: ServiceType) -> ServiceViewModel? {
        let logins = services.filter { $0.config.isEnabled && $0.config.serviceType == service }
        return logins.first { $0.account.map(AccountRegistry.shared.isPinned) == true } ?? logins.first
    }
}

@MainActor final class ThemeManager {
    var effectiveScheme: ColorScheme = .light
    var current: AppTheme { AppTheme(menuBar: MenuBarTheme()) }
}
struct MenuBarTheme { }
struct AppTheme { let menuBar: MenuBarTheme }

@MainActor final class AccountRegistry {
    static let shared = AccountRegistry(); private var pinned = Set<String>()
    func isPinned(_ account: ProviderAccount) -> Bool { pinned.contains(account.id) }
    func pin(_ account: ProviderAccount) { pinned.insert(account.id) }
}

#if BASELINE
// The 36080fc renderer predates the pulse and still draws the load cell.
extension MenuBarIconRenderer {
    static func beat(for service: ServiceViewModel, at date: Date) -> Double { 0 }
}
@MainActor final class SystemLoadMonitor {
    static let shared = SystemLoadMonitor()
    var cpu = 31.0; var gpu = 17.0; var ram = 53.0
    static func ramColor(_ value: Double) -> Color { Color(hue: min(max(value, 0), 100) / 300 + 0.5, saturation: 0.75, brightness: 0.95) }
}
enum AppDefaults {
    static let suiteName = "MenuBarRegression"
    static let userDefaults: UserDefaults = {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        return UserDefaults(suiteName: suiteName)!
    }()
}
#endif

@MainActor final class RedrawHarness {
    let state = AppState(); let theme = ThemeManager(); var renders = 0
    private let gate = MenuBarRenderGate()
    func tick(force: Bool = false) {
        let now = Date()
        guard gate.shouldRender(appState: state, themeManager: theme, at: now, force: force) else { return }
        let image = MenuBarIconRenderer.render(appState: state, themeManager: theme, animationDate: now)
        _ = image.tiffRepresentation
        renders += 1
    }
    /// Every tick renders: what the old 12 Hz heartbeat timer did.
    func renderUnconditionally() {
        let image = MenuBarIconRenderer.render(appState: state, themeManager: theme, animationDate: Date())
        _ = image.tiffRepresentation
        renders += 1
    }
}

@MainActor func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fputs("FAIL: \(message)\n", stderr); exit(1) }
}

@MainActor func run(seconds: TimeInterval, hertz: Double, _ body: () -> Void) {
    let begin = CFAbsoluteTimeGetCurrent()
    while CFAbsoluteTimeGetCurrent() - begin < seconds {
        body()
        RunLoop.current.run(until: Date().addingTimeInterval(1.0 / hertz))
    }
}

@main struct Main {
    @MainActor static func main() {
        let h = RedrawHarness(); let claude = ServiceViewModel(.claude); let codex = ServiceViewModel(.codex, usage: 65)
        h.state.services = [claude, codex]; h.tick(force: true)

        #if FIXED
        checkMeter()
        #endif

        // Agents consuming for five seconds, at each version's own frame rate.
        var start = h.renders
        #if BASELINE
        run(seconds: 5, hertz: 12) { h.renderUnconditionally() }
        #else
        run(seconds: 5, hertz: 5) { h.tick() }
        #endif
        let consuming = h.renders - start

        // Nothing consuming, nothing changing: no frames at all.
        claude.isConsuming = false; codex.isConsuming = false
        h.tick(force: true)
        start = h.renders
        #if BASELINE
        let idle = 0
        #else
        run(seconds: 2, hertz: 12) { h.tick() }
        let idle = h.renders - start
        check(idle == 0, "unchanged state redraws \(idle) times")
        check(consuming > 0, "a consuming agent must still pulse")
        #endif

        #if !BASELINE
        // Each input change draws exactly once.
        let eventBase = h.renders
        claude.usagePercentage += 1; claude.fiveHourUsage = claude.usagePercentage; h.tick(); check(h.renders == eventBase + 1, "usage change redraw")
        codex.config.isEnabled = false; h.tick(); check(h.renders == eventBase + 2, "disabled service redraw")
        h.theme.effectiveScheme = .dark; h.tick(); check(h.renders == eventBase + 3, "appearance redraw")
        codex.config.isEnabled = true; h.tick(); check(h.renders == eventBase + 4, "re-enabled service redraw")
        let alternate = ServiceViewModel(.codex, usage: 90, consuming: false)
        h.state.services.insert(alternate, at: 0)
        h.tick(); check(h.renders == eventBase + 5, "new representative redraw")
        AccountRegistry.shared.pin(ProviderAccount(id: codex.id.uuidString))
        codex.account = ProviderAccount(id: codex.id.uuidString)
        h.state.menuBarNeedsRedraw += 1
        h.tick(); check(h.renders == eventBase + 6, "pinned representative redraw")
        #endif

        #if BASELINE
        let baseline = true
        #else
        let baseline = false
        #endif
        print("PASS baseline=\(baseline) consuming5s=\(consuming) idle=\(idle)")
    }
}

#if FIXED
@MainActor private func checkMeter() {
    typealias Meter = MenuBarIconRenderer.Meter
    func meter(_ short: Double?, _ week: Double?) -> Meter {
        Meter(five: short, week: week, live: true, exhausted: false)
    }
    check(meter(nil, 79) == .weekly(height: 0.21), "weekly is vertical, never horizontal")
    check(meter(nil, 5) == .weekly(height: 0.95), "primary weekly-only window does not become a session")
    check(meter(35, nil) == .session(across: 0.65), "5h is always horizontal")
    check(meter(20, 55) == .dual(across: 0.8, height: 0.45), "dual meter keeps original axes")
    check(meter(20, 79) == .dual(across: 0.8, height: 0.21), "restoring 5h keeps weekly height")
    check(meter(100, 79) == .dual(across: 0, height: 0.21), "session depleted, weekly retained")
    check(meter(20, 100) == .dual(across: 0.8, height: 0), "week depleted")
    check(meter(nil, 100) == .weekly(height: 0) && meter(nil, 0) == .weekly(height: 1), "weekly endpoints")
    check(meter(nil, nil) == .unavailable && meter(nil, .nan) == .unavailable, "no invented quota")
    check(meter(-1, 79) == .weekly(height: 0.21) && meter(25, 101) == .session(across: 0.75), "bad inputs")
    check(Meter(five: 0, week: 2, live: false, exhausted: false) == .unavailable, "stale data is not a balance")
    check(Meter(five: nil, week: nil, live: false, exhausted: true) == .exhausted, "out differs from unknown")
    let h = RedrawHarness(), a = ServiceViewModel(.claude, usage: 79, consuming: false)
    let b = ServiceViewModel(.codex, usage: 5, consuming: false)
    h.state.services = [a, b]; a.fiveHourUsage = nil; b.fiveHourUsage = nil
    h.tick(); let first = h.renders
    a.showsMeter = false; h.tick(); check(h.renders == first + 1, "meter to unknown")
    a.isQuotaExhausted = true; h.tick(); check(h.renders == first + 2, "unknown to empty redraws")
    a.isQuotaExhausted = false; a.showsMeter = true; h.tick()
    let weeklyCount = h.renders
    a.fiveHourUsage = 30; h.tick(); check(h.renders == weeklyCount + 1, "weekly to dual redraws")
    a.fiveHourUsage = nil; h.tick(); check(h.renders == weeklyCount + 2, "dual to weekly redraws")
    let image = MenuBarIconRenderer.render(appState:h.state,themeManager:h.theme)
    check(image.size == NSSize(width:82,height:22), "stable original footprint")
    if let dir = ProcessInfo.processInfo.environment["AIM_METER_PREVIEW_DIR"] {
        let canvas = NSImage(size: NSSize(width: 206,height: 216)); canvas.lockFocus()
        func row(_ y: CGFloat) {
            for dark in [false,true] {
                NSAppearance(named: dark ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance {
                    let x: CGFloat = dark ? 103 : 0
                    NSColor(white:dark ? 0.14 : 0.985,alpha:1).setFill()
                    NSRect(x:x,y:y,width:103,height:36).fill()
                    let draw = MenuBarIconRenderer.render(appState:h.state,themeManager:h.theme)
                    draw.draw(at:NSPoint(x:x+10,y:y+7),from:.zero,operation:.sourceOver,fraction:1)
                }
            }
        }
        row(180) // Both weekly only: continuous levels, 21% and 95%.
        a.fiveHourUsage = 30; row(144) // Same weekly heights; only Claude gains a short window.
        a.sevenDayUsage = 52; b.fiveHourUsage = 60; b.sevenDayUsage = 12; row(108)
        a.sevenDayUsage = nil; b.sevenDayUsage = nil; row(72)
        a.fiveHourUsage = nil; b.fiveHourUsage = nil; a.sevenDayUsage = 100; b.sevenDayUsage = 0; row(36)
        a.showsMeter = false; b.showsMeter = false; b.isQuotaExhausted = true; row(0)
        canvas.unlockFocus()
        let png = NSBitmapImageRep(data: canvas.tiffRepresentation!)!.representation(using: .png,properties: [:])!
        try! png.write(to: URL(fileURLWithPath:dir).appendingPathComponent("meter.png"))
    }
    print("PASS: fixed axes, 7d height only, 5h width only, dual, empty, unknown, switching windows, render gate")
}
#endif
