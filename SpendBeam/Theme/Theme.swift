//
//  Theme.swift
//  SpendBeam
//
//  Central design system: money-green dark palette (with derived light variants),
//  typography, spacing tokens, gradients, glows and cached number formatters.
//  Colors use Color.dynamic(light:dark:) so the whole app re-tints instantly when
//  the user switches Theme in Settings (preferredColorScheme + @AppStorage).
//

import SwiftUI

// MARK: - Color helpers

extension Color {
    /// A color that automatically resolves to a light or dark hex based on the
    /// current interface style. This is what makes Settings' theme switch repaint
    /// the entire app without any per-view branching.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }

    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }
}

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }
}

// MARK: - App appearance preference

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.stars.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Theme namespace

enum Theme {

    // Backgrounds (dark = spec brand; light = derived clean money-green light)
    static let bg        = Color.dynamic(light: 0xF1F6F3, dark: 0x0E1714)
    static let bgDeep    = Color.dynamic(light: 0xE7EFEA, dark: 0x08110E)
    static let bgSoft    = Color.dynamic(light: 0xFFFFFF, dark: 0x16211C)
    static let card      = Color.dynamic(light: 0xFFFFFF, dark: 0x1A2620)
    static let cardHover = Color.dynamic(light: 0xEFF5F1, dark: 0x22332B)
    static let border    = Color.dynamic(light: 0xD7E5DD, dark: 0x2E4238)

    // Money-green
    static let primary       = Color.dynamic(light: 0x10B981, dark: 0x34D399)
    static let primaryActive = Color.dynamic(light: 0x059669, dark: 0x10B981)
    static let primaryHi     = Color.dynamic(light: 0x34D399, dark: 0x6EE7B7)

    // Attention → overrun
    static let amber = Color.dynamic(light: 0xD97706, dark: 0xF59E0B)
    static let red   = Color.dynamic(light: 0xDC2626, dark: 0xEF4444)

    // Status colors
    static let norm      = Color.dynamic(light: 0x10B981, dark: 0x34D399)
    static let spending  = Color.dynamic(light: 0x0EA5E9, dark: 0x38BDF8)
    static let nearLimit = Color.dynamic(light: 0xD97706, dark: 0xF59E0B)
    static let overrun   = Color.dynamic(light: 0xDC2626, dark: 0xEF4444)

    // Text
    static let textPrimary   = Color.dynamic(light: 0x0A1F18, dark: 0xECFDF5)
    static let textMono      = Color.dynamic(light: 0x06251B, dark: 0xFFFFFF)
    static let textSecondary = Color.dynamic(light: 0x5A7568, dark: 0xA7C3B5)
    static let textInactive  = Color.dynamic(light: 0x9CB3A8, dark: 0x5F7A6E)

    // Button text
    static let onPrimary   = Color(hex: 0x06251B)
    static let onSecondary = Color.dynamic(light: 0x0A4A36, dark: 0xD1FAE5)
    static let onDanger    = Color(hex: 0xFFFFFF)

    // Glows / shadow
    static let greenGlow   = Color(hex: 0x34D399, alpha: 0.30)
    static let overrunGlow = Color(hex: 0xEF4444, alpha: 0.30)
    static let shadow      = Color(hex: 0x000000, alpha: 0.55)

    // Gradients
    static var bgGradient: LinearGradient {
        LinearGradient(colors: [bg, bgDeep], startPoint: .top, endPoint: .bottom)
    }
    static var beamGradient: LinearGradient {
        LinearGradient(colors: [primaryHi, primary, primaryActive],
                       startPoint: .leading, endPoint: .trailing)
    }
    static var spendingGradient: LinearGradient {
        LinearGradient(colors: [Color.dynamic(light: 0x38BDF8, dark: 0x7DD3FC), spending],
                       startPoint: .leading, endPoint: .trailing)
    }
    static var warningGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: 0xFBBF24), amber],
                       startPoint: .leading, endPoint: .trailing)
    }
    static var overrunGradient: LinearGradient {
        LinearGradient(colors: [amber, red],
                       startPoint: .leading, endPoint: .trailing)
    }

    // Spacing scale
    enum Space {
        static let xs: CGFloat = 6
        static let s:  CGFloat = 10
        static let m:  CGFloat = 16
        static let l:  CGFloat = 22
        static let xl: CGFloat = 32
    }

    // Corner radii
    enum Radius {
        static let s:    CGFloat = 10
        static let m:    CGFloat = 16
        static let l:    CGFloat = 22
        static let pill: CGFloat = 100
    }

    // Typography
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold,     design: .rounded) }
    static func heading(_ size: CGFloat = 19) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular,  design: .rounded) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium,   design: .rounded) }
    /// Monospaced — used for every money amount in the app (spec requirement).
    static func mono(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
    static func monoBold(_ size: CGFloat = 22) -> Font { .system(size: size, weight: .heavy, design: .monospaced) }
}

// MARK: - Cached formatters (iOS 14 safe — no .formatted())

enum Formatters {

    static func currency(_ value: Double, code: String, symbol: String) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = code
        f.currencySymbol = symbol
        f.maximumFractionDigits = value.rounded() == value ? 0 : 2
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(symbol)\(Int(value))"
    }

    /// Compact money for tight spots (e.g. "$12.5k").
    static func compactCurrency(_ value: Double, symbol: String) -> String {
        let abs = Swift.abs(value)
        let sign = value < 0 ? "-" : ""
        if abs >= 1_000_000 { return "\(sign)\(symbol)\(decimal(abs / 1_000_000, digits: 1))M" }
        if abs >= 1_000 { return "\(sign)\(symbol)\(decimal(abs / 1_000, digits: 1))k" }
        return "\(sign)\(symbol)\(Int(abs))"
    }

    /// Unformatted numeric string for editable text fields.
    static func plain(_ value: Double) -> String {
        if value == value.rounded() { return String(Int(value)) }
        return String(format: "%.2f", value)
    }

    static func decimal(_ value: Double, digits: Int = 1) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = digits
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded()))%"
    }

    private static let mediumDate: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f
    }()
    private static let shortDate: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f
    }()
    private static let dayTime: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f
    }()

    static func date(_ d: Date) -> String { mediumDate.string(from: d) }
    static func shortDate(_ d: Date) -> String { shortDate.string(from: d) }
    static func dateTime(_ d: Date) -> String { dayTime.string(from: d) }
}

// MARK: - Currency catalog used by onboarding & settings

struct CurrencyOption: Identifiable, Equatable {
    var id: String { code }
    let code: String
    let symbol: String
    let name: String
}

enum CurrencyCatalog {
    static let all: [CurrencyOption] = [
        CurrencyOption(code: "USD", symbol: "$",  name: "US Dollar"),
        CurrencyOption(code: "EUR", symbol: "€",  name: "Euro"),
        CurrencyOption(code: "GBP", symbol: "£",  name: "British Pound"),
        CurrencyOption(code: "RUB", symbol: "₽",  name: "Russian Ruble"),
        CurrencyOption(code: "PLN", symbol: "zł", name: "Polish Zloty"),
        CurrencyOption(code: "UAH", symbol: "₴",  name: "Ukrainian Hryvnia"),
        CurrencyOption(code: "CAD", symbol: "$",  name: "Canadian Dollar"),
        CurrencyOption(code: "AUD", symbol: "$",  name: "Australian Dollar"),
        CurrencyOption(code: "INR", symbol: "₹",  name: "Indian Rupee"),
        CurrencyOption(code: "JPY", symbol: "¥",  name: "Japanese Yen")
    ]
    static func option(for code: String) -> CurrencyOption {
        all.first { $0.code == code } ?? all[0]
    }
}
