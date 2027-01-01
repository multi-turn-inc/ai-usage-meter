import SwiftUI

struct RootViewModifier: ViewModifier {
    @Environment(\.updateSize) private var updateSize

    @State private var scenePhase: ScenePhase = .background

    @State private var availableHeight: CGFloat = .infinity

    // A menu-bar panel grows down from its anchor. Keep its bottom above
    // the Dock, including when opened on another display.
    static func viewportHeight(top: CGFloat, visibleFrame: CGRect) -> CGFloat {
        max(1, floor(min(top, visibleFrame.maxY) - visibleFrame.minY - 12))
    }

    let windowTitle: String
    let maxContentHeight: CGFloat

    func body(content: Content) -> some View {
        content
            .environment(\.scenePhase, scenePhase)
            .edgesIgnoringSafeArea(.all)
            // Cap the ideal height so inner ScrollViews are proposed the cap and
            // actually scroll; without this, .fixedSize() lays content out at full
            // ideal height and everything past the window clamp is clipped.
            .frame(maxHeight: min(maxContentHeight, availableHeight), alignment: .top)
            .background(
                GeometryReader { geometry in
                    Color.clear
                        .onAppear {
                            updateSize?(size: geometry.size)
                        }
                        .onChange(of: geometry.size) { _, _ in
                            updateSize?(size: geometry.size)
                        }
                }
            )
            .fixedSize()
            .frame(
                minWidth: 0,
                maxWidth: .infinity,
                minHeight: 0,
                maxHeight: .infinity,
                alignment: .top
            )
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { notification in
                guard
                    let window = notification.object as? NSWindow,
                    window.title == windowTitle,
                    scenePhase != .active
                else {
                    return
                }
                if let screen = window.screen {
                    availableHeight = Self.viewportHeight(top: window.frame.maxY, visibleFrame: screen.visibleFrame)
                }
                scenePhase = .active
            }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { notification in
                guard
                    let window = notification.object as? NSWindow,
                    window.title == windowTitle,
                    scenePhase != .background
                else {
                    return
                }
                scenePhase = .background
            }
    }
}
