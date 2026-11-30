import SwiftUI
import UIKit
import PothosKit

/// PÓTHOS design tokens – "Ancient Philosophy meets Modern Executive Luxury".
/// Dark mode is the default; the light mode uses warm ivory/parchment tones.
/// Colours were adjusted where needed to keep WCAG AA contrast for text.
enum Theme {
    static let background = Color.dynamic(light: 0xF3EDE1, dark: 0x101010)
    static let backgroundSecondary = Color.dynamic(light: 0xEAE2D2, dark: 0x181818)
    static let surface = Color.dynamic(light: 0xFBF8F1, dark: 0x222222)
    static let surfaceRaised = Color.dynamic(light: 0xFFFFFF, dark: 0x2A2A2A)
    static let accent = Color.dynamic(light: 0x86683A, dark: 0xB89B61)
    static let accentSoft = Color.dynamic(light: 0x86683A, dark: 0xB89B61).opacity(0.16)
    static let textPrimary = Color.dynamic(light: 0x1E1A15, dark: 0xEEE9DF)
    static let textSecondary = Color.dynamic(light: 0x5F574C, dark: 0xA8A8A8)
    static let border = Color.dynamic(light: 0xD8CDB8, dark: 0x353535)
    static let positive = Color.dynamic(light: 0x4F6B3A, dark: 0x9BB07A)
    static let caution = Color.dynamic(light: 0x9A5B1E, dark: 0xD9A35C)

    static let cornerRadius: CGFloat = 16
    static let spacing: CGFloat = 16

    /// Applies the navigation bar typography (serif large titles).
    static func configureAppearance() {
        let serif = UIFont.preferredFont(forTextStyle: .largeTitle).fontDescriptor.withDesign(.serif)
        let serifTitle = UIFont.preferredFont(forTextStyle: .headline).fontDescriptor.withDesign(.serif)
        let appearance = UINavigationBar.appearance()
        if let serif {
            appearance.largeTitleTextAttributes = [.font: UIFont(descriptor: serif.withSymbolicTraits(.traitBold) ?? serif, size: 0)]
        }
        if let serifTitle {
            appearance.titleTextAttributes = [.font: UIFont(descriptor: serifTitle, size: 0)]
        }
    }
}

extension Pillar {
    var color: Color {
        switch self {
        case .alexander: return Color.dynamic(light: 0x8C5D24, dark: 0xC79A5B)
        case .aristotle: return Color.dynamic(light: 0x56643A, dark: 0x99A777)
        case .aurelius: return Color.dynamic(light: 0x435777, dark: 0x8498B5)
        case .machiavelli: return Color.dynamic(light: 0x7A2E3B, dark: 0xB86B78)
        }
    }
}

extension GoalStatus {
    var color: Color {
        switch self {
        case .planned: return Theme.textSecondary
        case .active, .onTrack: return Theme.positive
        case .atRisk, .delayed: return Theme.caution
        case .paused: return Theme.textSecondary
        case .completed: return Theme.accent
        case .discarded: return Theme.textSecondary
        }
    }
}

extension Color {
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .light ? UIColor(hex: light) : UIColor(hex: dark)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }
}

extension Font {
    /// Serif display font for important headings and philosophical impulses.
    static let pothosDisplay = Font.system(.largeTitle, design: .serif).weight(.semibold)
    static let pothosTitle = Font.system(.title2, design: .serif).weight(.semibold)
    static let pothosTitle3 = Font.system(.title3, design: .serif).weight(.semibold)
    static let pothosHeadline = Font.system(.headline, design: .serif)
    static let pothosQuote = Font.system(.body, design: .serif).italic()
    static let pothosCaption = Font.system(.caption, design: .default).weight(.medium)
}

extension View {
    /// Standard background for lists and forms.
    func pothosBackground() -> some View {
        self.scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }

    /// Small uppercase overline style.
    func overline() -> some View {
        self.font(.caption2.weight(.semibold))
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(Theme.textSecondary)
    }
}
