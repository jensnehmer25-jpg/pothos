import SwiftUI
import PothosKit

/// Elevated content container used on dashboards.
struct Card<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(padding)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 0.5)
        )
    }
}

/// Header row of a card: symbol, title and optional trailing content.
struct CardHeader<Trailing: View>: View {
    let title: String
    var symbol: String? = nil
    var tint: Color = Theme.accent
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
            }
            Text(title)
                .overline()
            Spacer(minLength: 8)
            trailing
        }
    }
}

extension CardHeader where Trailing == EmptyView {
    init(title: String, symbol: String? = nil, tint: Color = Theme.accent) {
        self.init(title: title, symbol: symbol, tint: tint) { EmptyView() }
    }
}

struct ProgressBar: View {
    let value: Double
    var tint: Color = Theme.accent
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.border.opacity(0.6))
                Capsule().fill(tint)
                    .frame(width: max(0, min(1, value.isFinite ? value : 0)) * geo.size.width)
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(Text(NumberText.percent(value)))
    }
}

struct ProgressRing: View {
    let value: Double
    var tint: Color = Theme.accent
    var lineWidth: CGFloat = 6
    var label: String? = nil

    var body: some View {
        ZStack {
            Circle().stroke(Theme.border.opacity(0.6), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, value.isFinite ? value : 0)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if let label {
                Text(label)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(label ?? NumberText.percent(value)))
    }
}

struct PillarBadge: View {
    let pillar: Pillar
    var compact = false

    var body: some View {
        Label(compact ? "" : pillar.label, systemImage: pillar.symbol)
            .labelStyle(compact ? AnyLabelStyle(.iconOnly) : AnyLabelStyle(.titleAndIcon))
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, 4)
            .foregroundStyle(pillar.color)
            .background(pillar.color.opacity(0.14), in: Capsule())
            .accessibilityLabel(Text(pillar.label))
    }
}

/// Type-erased label style (to switch styles conditionally).
struct AnyLabelStyle: LabelStyle {
    private let make: (Configuration) -> AnyView
    init<S: LabelStyle>(_ style: S) {
        make = { AnyView(style.makeBody(configuration: $0)) }
    }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}

struct StatusBadge: View {
    let status: GoalStatus
    var body: some View {
        Label(status.label, systemImage: status.symbol)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(status.color)
            .background(status.color.opacity(0.14), in: Capsule())
    }
}

struct StatTile: View {
    let title: String
    let value: String
    var caption: String? = nil
    var symbol: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).foregroundStyle(Theme.accent).font(.caption) }
                Text(title).overline()
            }
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let caption {
                Text(caption).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct EmptyHint: View {
    let title: String
    let message: String
    var symbol: String = "sparkles"

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(Theme.accent)
            Text(title).font(.pothosHeadline).foregroundStyle(Theme.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .accessibilityElement(children: .combine)
    }
}

/// A calm informational banner (never shaming).
struct InfoBanner: View {
    let text: String
    var symbol: String = "info.circle"
    var tint: Color = Theme.accent

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(tint)
            Text(text).font(.footnote).foregroundStyle(Theme.textPrimary)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A row used in navigation lists (hub screens).
struct HubRow: View {
    let title: String
    let subtitle: String
    let symbol: String
    var tint: Color = Theme.accent
    var badge: String? = nil

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2)
                }
            }
            Spacer(minLength: 4)
            if let badge {
                Text(badge)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Theme.accent, in: Capsule())
                    .foregroundStyle(Color.black)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// Checkbox-style toggle button with haptic feedback.
struct CheckCircle: View {
    let isOn: Bool
    var tint: Color = Theme.accent
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
            .font(.system(size: size * 0.85, weight: .regular))
            .foregroundStyle(isOn ? tint : Theme.textSecondary)
            .frame(width: size, height: size)
            .contentTransition(.symbolEffect(.replace))
    }
}

/// Section caption used inside scroll views.
struct SectionCaption: View {
    let text: String
    var body: some View {
        Text(text).overline().frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
    }
}

/// A short serif quote block (manifesto, impulses).
struct QuoteBlock: View {
    let text: String
    var source: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle().fill(Theme.accent).frame(width: 2)
            VStack(alignment: .leading, spacing: 6) {
                Text(text)
                    .font(.pothosQuote)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let source {
                    Text(source).font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
