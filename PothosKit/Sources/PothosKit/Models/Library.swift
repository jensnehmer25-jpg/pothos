import Foundation

/// Reflection after finishing a book (section 13.6 "Knowledge to Action").
/// Answers keyed by `QuestionCatalog.bookReflection` keys.
public struct BookReflection: Codable, Hashable, Sendable {
    public var answers: [String: String] = [:]
    public var date = Date()
    public init() {}
}

public struct Book: PothosEntity {
    public static let kind: EntityKind = .book
    public var id = UUID()
    public var title = ""
    public var author = ""
    /// File name of the locally stored cover (in the media folder).
    public var coverFile: String?
    /// Remote cover URL (only used if loaded via book search).
    public var coverURL: String?
    public var isbn = ""
    public var year: Int?
    public var category = ""
    public var language = ""
    public var format: BookFormat = .physical
    public var pageCount: Int?
    public var currentPage = 0
    /// Audiobooks: total and current minutes.
    public var audioMinutesTotal: Int?
    public var audioMinutesCurrent = 0
    /// Optional manual progress (0…1) – used if no page / minute data exists.
    public var manualProgress: Double?
    public var status: ReadingStatus = .wishlist
    /// 1 … 5
    public var priority = 3
    /// 1 … 5 personal rating
    public var rating: Int?
    public var pillars: [Pillar] = []
    public var traitIDs: [UUID] = []
    public var goalIDs: [UUID] = []
    public var summary = ""
    public var insights = ""
    public var notes = ""
    public var actionSteps = ""
    /// Critical classification (e.g. for books about power).
    public var criticalNote = ""
    public var startDay: LocalDay?
    public var finishDay: LocalDay?
    public var rereadDay: LocalDay?
    public var reflection: BookReflection?
    /// Seed key for the curated starter library.
    public var seedKey: String?
    public var sortIndex = 0
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}
}

public struct BookNote: PothosEntity {
    public static let kind: EntityKind = .bookNote
    public var id = UUID()
    public var bookID = UUID()
    public var kind: BookNoteKind = .note
    public var text = ""
    /// Page (or minute for audiobooks) – entered by the user.
    public var page: Int?
    public var createdAt = Date()
    /// Set when converted into a knowledge entry.
    public var knowledgeID: UUID?
    public init() {}
}

public struct ReadingSession: PothosEntity {
    public static let kind: EntityKind = .readingSession
    public var id = UUID()
    public var bookID = UUID()
    public var day = LocalDay.today()
    public var pagesRead = 0
    /// Page (or audio minute) reached at the end of the session.
    public var endPosition: Int?
    public var minutes = 0
    public var note = ""
    public var insight = ""
    public var createdAt = Date()
    public init() {}
}

public struct KnowledgeEntry: PothosEntity {
    public static let kind: EntityKind = .knowledge
    public var id = UUID()
    public var kind: KnowledgeKind = .idea
    public var title = ""
    public var body = ""
    /// Source / author for quotes and models.
    public var source = ""
    public var tags: [String] = []
    public var bookID: UUID?
    public var goalIDs: [UUID] = []
    public var traitIDs: [UUID] = []
    public var lifeAreaIDs: [UUID] = []
    public var linkedEntryIDs: [UUID] = []
    /// IDs of goals / habits / tasks derived from this entry.
    public var derivedIDs: [UUID] = []
    public var reviewInterval: ReviewInterval = .none
    public var nextReviewDay: LocalDay?
    public var lastReviewedDay: LocalDay?
    public var isFavorite = false
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}
}
