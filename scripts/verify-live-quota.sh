#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
work=$(mktemp -d "${TMPDIR:-/tmp}/live-quota.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/home"
# Volatile defaults so fixture actions never touch the user's preferences.
cat > "$work/Defaults.swift" <<'SWIFT'
import Foundation
enum AppDefaults {
    static let userDefaults: UserDefaults = {
        let d = UserDefaults(suiteName: "local.fixture." + UUID().uuidString)!
        d.setVolatileDomain(["appLanguage":"ko"], forName: UserDefaults.argumentDomain)
        return d
    }()
}
SWIFT
# Use the same SwiftPM compiler plugins as the application. No product entry
# point, dependencies, login discovery or self-updater in this offline package.
cp -R Sources "$work/"
app="$work/Sources/AIUsageMeter"
cp "$work/Defaults.swift" "$app/Services/AppDefaults.swift"
cp Tests/RegressionSupport/LiveQuota/main.swift "$app/AIUsageMonitorApp.swift"
cat > "$work/Package.swift" <<'SWIFT'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "QuotaRegression", platforms: [.macOS("26.0")], targets: [
    .target(name: "AIUsageMeterCore"),
    .executableTarget(name: "Verify", dependencies: ["AIUsageMeterCore"], path: "Sources/AIUsageMeter",
                      exclude: ["Resources/Icons", "Resources/Scripts"])
])
SWIFT
swift build --package-path "$work" --disable-sandbox -j 4
HOME="$work/home" CFFIXED_USER_HOME="$work/home" AIM_BLOG_RENDER_FIXTURE=1 AIM_BLOG_RENDER=1 "$work/.build/debug/Verify"
