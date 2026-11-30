import Foundation

// MARK: - Language

/// Languages supported by PÓTHOS. German is primary; English is prepared.
public enum AppLanguage: String, Codable, CaseIterable, Sendable, Identifiable {
    case de, en
    public var id: String { rawValue }

    /// The language used by PothosKit for generated texts (seed data, mentor,
    /// notification texts, enum labels). Set by the app from the settings.
    nonisolated(unsafe) public static var current: AppLanguage = .de

    public var displayName: String {
        switch self {
        case .de: return "Deutsch"
        case .en: return "English"
        }
    }

    public var locale: Locale { Locale(identifier: self == .de ? "de_DE" : "en_US") }
}

/// A bilingual text used for seed content and generated texts.
public struct L: Sendable, Hashable, Codable {
    public let de: String
    public let en: String

    public init(_ de: String, _ en: String) {
        self.de = de
        self.en = en
    }

    public func callAsFunction(_ language: AppLanguage = .current) -> String {
        switch language {
        case .de: return de
        case .en: return en.isEmpty ? de : en
        }
    }

    public var text: String { self(.current) }
}

/// Every enum with a user-facing label adopts this.
public protocol LabeledEnum: CaseIterable, Hashable, Identifiable, RawRepresentable where RawValue == String {
    var localized: L { get }
}

public extension LabeledEnum {
    var id: String { rawValue }
    var label: String { localized.text }
}

// MARK: - JSON value

/// A type-erased JSON value used for backups and schema migrations.
public enum JSONValue: Codable, Equatable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null; return }
        if let b = try? c.decode(Bool.self) { self = .bool(b); return }
        if let n = try? c.decode(Double.self) { self = .number(n); return }
        if let s = try? c.decode(String.self) { self = .string(s); return }
        if let a = try? c.decode([JSONValue].self) { self = .array(a); return }
        if let o = try? c.decode([String: JSONValue].self) { self = .object(o); return }
        throw DecodingError.dataCorruptedError(in: c, debugDescription: "Unsupported JSON value")
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let b): try c.encode(b)
        case .number(let n):
            if n.rounded() == n && abs(n) < 9.0e15 { try c.encode(Int64(n)) } else { try c.encode(n) }
        case .string(let s): try c.encode(s)
        case .array(let a): try c.encode(a)
        case .object(let o): try c.encode(o)
        }
    }

    public subscript(key: String) -> JSONValue? {
        get { if case .object(let o) = self { return o[key] } else { return nil } }
        set {
            guard case .object(var o) = self else { return }
            o[key] = newValue
            self = .object(o)
        }
    }

    public var stringValue: String? { if case .string(let s) = self { return s } else { return nil } }
    public var objectValue: [String: JSONValue]? { if case .object(let o) = self { return o } else { return nil } }
}

// MARK: - Coding

public enum PothosCoding {
    /// ISO-8601 with fractional seconds; decoding also accepts plain ISO-8601
    /// and numeric timestamps for robust imports.
    public static func makeEncoder(pretty: Bool = false) -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, enc in
            var c = enc.singleValueContainer()
            try c.encode(formatDate(date))
        }
        encoder.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
        return encoder
    }

    public static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { dec in
            let c = try dec.singleValueContainer()
            if let s = try? c.decode(String.self) {
                if let d = parseDate(s) { return d }
                throw DecodingError.dataCorruptedError(in: c, debugDescription: "Invalid date '\(s)'")
            }
            let n = try c.decode(Double.self)
            return Date(timeIntervalSince1970: n)
        }
        return decoder
    }

    public static func formatDate(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.string(from: date)
    }

    public static func parseDate(_ s: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)
    }
}

// MARK: - Text search

public enum TextSearch {
    /// Case- and diacritic-insensitive normalisation ("Ärger" ~ "arger").
    public static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// True if every whitespace-separated token of `query` occurs in one of the fields.
    public static func matches(_ query: String, _ fields: [String]) -> Bool {
        let tokens = normalize(query).split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !tokens.isEmpty else { return true }
        let haystack = normalize(fields.joined(separator: " \u{1F} "))
        return tokens.allSatisfy { haystack.contains($0) }
    }
}

// MARK: - Small helpers

public extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isBlank: Bool { trimmed.isEmpty }
    var nilIfBlank: String? { isBlank ? nil : self }
}

public extension Comparable {
    func clamped(_ lower: Self, _ upper: Self) -> Self { min(max(self, lower), upper) }
}

public extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

public enum NumberText {
    /// Formats a number without trailing zeros: 3 → "3", 2.5 → "2,5" (de).
    public static func format(_ value: Double, maxFraction: Int = 2, language: AppLanguage = .current) -> String {
        let f = NumberFormatter()
        f.locale = language.locale
        f.numberStyle = .decimal
        f.maximumFractionDigits = maxFraction
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? String(value)
    }

    public static func currency(_ value: Double, code: String, language: AppLanguage = .current) -> String {
        let f = NumberFormatter()
        f.locale = language.locale
        f.numberStyle = .currency
        f.currencyCode = code
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(Int(value)) \(code)"
    }

    public static func percent(_ value: Double, language: AppLanguage = .current) -> String {
        "\(Int((value * 100).rounded())) %"
    }

    /// Parses user input accepting both "," and "." as decimal separator.
    public static func parse(_ text: String) -> Double? {
        let cleaned = text.trimmed.replacingOccurrences(of: " ", with: "")
        guard !cleaned.isEmpty else { return nil }
        if let v = Double(cleaned) { return v }
        let swapped: String
        if cleaned.contains(",") {
            swapped = cleaned.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        } else {
            swapped = cleaned.replacingOccurrences(of: "'", with: "")
        }
        return Double(swapped)
    }
}

/// Deterministic, platform-independent string hash (FNV-1a 64 bit).
/// Used for stable daily suggestions – `Hasher` is randomly seeded per launch.
public enum StableHash {
    public static func fnv1a(_ s: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in s.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }
}
