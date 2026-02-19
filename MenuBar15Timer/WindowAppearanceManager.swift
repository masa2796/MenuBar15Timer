import AppKit
import SwiftUI

@MainActor
final class WindowAppearanceManager: ObservableObject {
    private enum Keys {
        static let red = "windowColor.red"
        static let green = "windowColor.green"
        static let blue = "windowColor.blue"
        static let opacity = "windowColor.opacity"
    }

    @Published private(set) var red: Double
    @Published private(set) var green: Double
    @Published private(set) var blue: Double
    @Published private(set) var opacity: Double

    init() {
        let defaults = UserDefaults.standard
        red = Self.clamp(defaults.object(forKey: Keys.red) as? Double ?? 0.12)
        green = Self.clamp(defaults.object(forKey: Keys.green) as? Double ?? 0.14)
        blue = Self.clamp(defaults.object(forKey: Keys.blue) as? Double ?? 0.18)
        opacity = Self.clamp(defaults.object(forKey: Keys.opacity) as? Double ?? 0.90)
    }

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    var panelBackgroundColor: NSColor {
        NSColor(deviceRed: red, green: green, blue: blue, alpha: opacity)
    }

    func setColor(_ color: Color) {
        guard let nsColor = NSColor(color).usingColorSpace(.deviceRGB) else { return }
        red = Self.clamp(Double(nsColor.redComponent))
        green = Self.clamp(Double(nsColor.greenComponent))
        blue = Self.clamp(Double(nsColor.blueComponent))
        persist()
    }

    func setOpacity(_ value: Double) {
        opacity = Self.clamp(value)
        persist()
    }

    private func persist() {
        let defaults = UserDefaults.standard
        defaults.set(red, forKey: Keys.red)
        defaults.set(green, forKey: Keys.green)
        defaults.set(blue, forKey: Keys.blue)
        defaults.set(opacity, forKey: Keys.opacity)
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
