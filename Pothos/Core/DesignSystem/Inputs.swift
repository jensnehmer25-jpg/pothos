import SwiftUI
import PothosKit

// MARK: - Binding helpers

extension Binding where Value == [String: String] {
    /// Binding to a single answer in an answers dictionary.
    func key(_ key: String) -> Binding<String> {
        Binding<String>(get: { self.wrappedValue[key] ?? "" }, set: { self.wrappedValue[key] = $0 })
    }
}

extension Binding where Value == LocalDay {
    var asDate: Binding<Date> {
        Binding<Date>(get: { self.wrappedValue.noon() }, set: { self.wrappedValue = LocalDay($0) })
    }
}

extension Binding where Value == Int? {
    func or(_ fallback: Int) -> Binding<Int> {
        Binding<Int>(get: { self.wrappedValue ?? fallback }, set: { self.wrappedValue = $0 })
    }
}

// MARK: - Text

/// Multi-line text input for reflections.
struct LongTextField: View {
    let title: String
    @Binding var text: String
    var prompt: String? = nil
    var minLines = 2

    var body: some View {
        TextField(title, text: $text, prompt: prompt.map { Text($0) }, axis: .vertical)
            .lineLimit(minLines...12)
    }
}

/// A list of reflective questions bound to an answers dictionary.
struct QuestionFields: View {
    let questions: [Question]
    @Binding var answers: [String: String]

    var body: some View {
        ForEach(questions) { q in
            Section {
                LongTextField(title: q.prompt.text, text: $answers.key(q.key), prompt: q.hint?.text)
            } header: {
                Text(q.prompt.text)
                    .font(.subheadline.weight(.medium))
                    .textCase(nil)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
    }
}

// MARK: - Numbers

/// Optional decimal input accepting "," and ".".
struct NumberField: View {
    let title: String
    @Binding var value: Double?
    var unit: String = ""
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("–", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .focused($focused)
                .frame(maxWidth: 140)
            if !unit.isEmpty { Text(unit).foregroundStyle(Theme.textSecondary) }
        }
        .onAppear { text = value.map { NumberText.format($0, maxFraction: 4) } ?? "" }
        .onChange(of: text) { _, newValue in
            value = NumberText.parse(newValue)
        }
        .onChange(of: value) { _, newValue in
            if !focused { text = newValue.map { NumberText.format($0, maxFraction: 4) } ?? "" }
        }
    }
}

/// Optional integer input.
struct IntField: View {
    let title: String
    @Binding var value: Int?
    var unit: String = ""

    var body: some View {
        NumberField(title: title, value: Binding<Double?>(
            get: { value.map(Double.init) },
            set: { value = $0.map { Int($0.rounded()) } }
        ), unit: unit)
    }
}

/// 1…10 (or custom range) rating with tappable dots. Tapping the current value clears it.
struct RatingRow: View {
    let title: String
    @Binding var value: Int?
    var range: ClosedRange<Int> = 1...10
    var tint: Color = Theme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Text(value.map { "\($0) / \(range.upperBound)" } ?? "–")
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
            }
            HStack(spacing: 6) {
                ForEach(Array(range), id: \.self) { n in
                    let active = (value ?? 0) >= n
                    Button {
                        value = value == n ? nil : n
                    } label: {
                        Circle()
                            .fill(active ? tint : Theme.border.opacity(0.5))
                            .frame(height: 22)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("\(n)"))
                }
            }
        }
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .contain)
        .accessibilityValue(Text(value.map { "\($0)" } ?? "–"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, (value ?? range.lowerBound - 1) + 1)
            case .decrement: value = max(range.lowerBound, (value ?? range.lowerBound + 1) - 1)
            @unknown default: break
            }
        }
    }
}

/// 1…5 scale as a segmented picker.
struct ScalePicker: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...5

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline)
            Picker(title, selection: $value) {
                ForEach(Array(range), id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}

// MARK: - Dates

struct DayField: View {
    let title: String
    @Binding var day: LocalDay

    var body: some View {
        DatePicker(title, selection: $day.asDate, displayedComponents: .date)
    }
}

struct OptionalDayField: View {
    let title: String
    @Binding var day: LocalDay?
    var defaultDay: LocalDay = .today()

    var body: some View {
        Toggle(title, isOn: Binding<Bool>(
            get: { day != nil },
            set: { day = $0 ? (day ?? defaultDay) : nil }
        ))
        if day != nil {
            DatePicker(title, selection: Binding<Date>(
                get: { (day ?? defaultDay).noon() },
                set: { day = LocalDay($0) }
            ), displayedComponents: .date)
            .labelsHidden()
        }
    }
}

struct TimeField: View {
    let title: String
    @Binding var hour: Int
    @Binding var minute: Int

    var body: some View {
        DatePicker(title, selection: Binding<Date>(
            get: { Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date() },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                hour = c.hour ?? hour
                minute = c.minute ?? minute
            }
        ), displayedComponents: .hourAndMinute)
    }
}

// MARK: - Pillars, tags, links

struct PillarSelector: View {
    @Binding var selection: [Pillar]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Pillar.allCases) { p in
                let on = selection.contains(p)
                Button {
                    if on { selection.removeAll { $0 == p } } else { selection.append(p) }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: p.symbol)
                        Text(p.label).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundStyle(on ? p.color : Theme.textSecondary)
                    .background(on ? p.color.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(on ? p.color : Theme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

struct TagEditor: View {
    @Binding var tags: [String]
    var suggestions: [String] = []
    @State private var input = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !tags.isEmpty {
                FlowLayout(spacing: 6) {
                    ForEach(tags, id: \.self) { tag in
                        Button {
                            tags.removeAll { $0 == tag }
                        } label: {
                            Label(tag, systemImage: "xmark")
                                .labelStyle(TrailingIconLabelStyle())
                                .font(.caption)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Theme.accentSoft, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            HStack {
                TextField("Tag hinzufügen", text: $input)
                    .textInputAutocapitalization(.never)
                    .onSubmit(add)
                Button("Hinzufügen", action: add).disabled(input.isBlank)
            }
            let open = suggestions.filter { !tags.contains($0) && (input.isEmpty || $0.localizedCaseInsensitiveContains(input)) }.prefix(8)
            if !open.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(Array(open), id: \.self) { s in
                            Button("#\(s)") { tags.append(s) }
                                .font(.caption)
                                .buttonStyle(.bordered)
                        }
                    }
                }
            }
        }
    }

    private func add() {
        let t = input.trimmed
        guard !t.isEmpty, !tags.contains(t) else { input = ""; return }
        tags.append(t)
        input = ""
    }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon.font(.caption2)
        }
    }
}

/// Simple flow layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// Item for multi-selection pickers.
struct PickItem: Identifiable, Hashable {
    let id: UUID
    let title: String
    var subtitle: String = ""
}

/// Navigation row that opens a multi-selection list of entities.
struct MultiPickerLink: View {
    let title: String
    let items: [PickItem]
    @Binding var selection: [UUID]

    var body: some View {
        NavigationLink {
            MultiPickerList(title: title, items: items, selection: $selection)
        } label: {
            HStack {
                Text(title)
                Spacer()
                Text(selection.isEmpty ? "–" : "\(selection.count)")
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

struct MultiPickerList: View {
    let title: String
    let items: [PickItem]
    @Binding var selection: [UUID]
    @State private var query = ""

    var body: some View {
        List {
            if items.isEmpty {
                Text("Noch keine Einträge vorhanden.").foregroundStyle(Theme.textSecondary)
            }
            ForEach(items.filter { query.isEmpty || TextSearch.matches(query, [$0.title, $0.subtitle]) }) { item in
                Button {
                    if selection.contains(item.id) { selection.removeAll { $0 == item.id } } else { selection.append(item.id) }
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(item.title).foregroundStyle(Theme.textPrimary)
                            if !item.subtitle.isEmpty { Text(item.subtitle).font(.caption).foregroundStyle(Theme.textSecondary) }
                        }
                        Spacer()
                        if selection.contains(item.id) { Image(systemName: "checkmark").foregroundStyle(Theme.accent) }
                    }
                }
            }
        }
        .searchable(text: $query)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .pothosBackground()
    }
}

/// Single optional selection (e.g. parent goal, life area).
struct SinglePickerLink: View {
    let title: String
    let items: [PickItem]
    @Binding var selection: UUID?
    var noneLabel = "Keine Auswahl"

    var body: some View {
        Picker(title, selection: $selection) {
            Text(noneLabel).tag(UUID?.none)
            ForEach(items) { item in
                Text(item.title).tag(UUID?.some(item.id))
            }
        }
    }
}
