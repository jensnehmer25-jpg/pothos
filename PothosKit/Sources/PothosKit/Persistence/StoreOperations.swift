import Foundation

/// Domain-level operations on top of the generic store. All invariants
/// (uniqueness per day, cascades, history) are enforced here and tested.
@MainActor
public extension PothosStore {

    // MARK: Singletons

    var settings: AppSettings { appSettings.items.first ?? AppSettings() }

    func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        var s = settings
        mutate(&s)
        s.updatedAt = now()
        save(s)
    }

    var profile: UserProfile { profiles.items.first ?? UserProfile() }

    func updateProfile(_ mutate: (inout UserProfile) -> Void) {
        var p = profile
        mutate(&p)
        p.updatedAt = now()
        save(p)
    }

    var manifesto: Manifesto? { manifestos.items.first }

    /// Saves the manifesto text and keeps the previous text as a version.
    func saveManifesto(text: String, showOnDashboard: Bool) {
        var m = manifesto ?? Manifesto()
        if m.text != text && !m.text.isBlank {
            m.versions.append(TextVersion(date: m.updatedAt, text: m.text))
        }
        m.text = text
        m.showOnDashboard = showOnDashboard
        m.updatedAt = now()
        save(m)
    }

    // MARK: Identity (versioned)

    var currentIdentity: IdentitySnapshot? {
        identitySnapshots.items.max { $0.createdAt < $1.createdAt }
    }

    var identityHistory: [IdentitySnapshot] {
        identitySnapshots.items.sorted { $0.createdAt > $1.createdAt }
    }

    /// Saves identity answers. Creates a new version unless the latest version
    /// is from today (then it is updated) or nothing changed.
    func saveIdentity(answers: [String: String], note: String = "") {
        let cleaned = answers.filter { !$0.value.isBlank }
        if var latest = currentIdentity {
            if latest.answers == cleaned { return }
            if latest.day == today {
                latest.answers = cleaned
                latest.createdAt = now()
                if !note.isBlank { latest.note = note }
                save(latest)
                return
            }
        }
        var snapshot = IdentitySnapshot()
        snapshot.answers = cleaned
        snapshot.createdAt = now()
        snapshot.day = today
        snapshot.note = note
        save(snapshot)
    }

    // MARK: Values

    var selectedValues: [PersonalValue] {
        values.items.filter(\.isSelected).sorted { $0.rank < $1.rank }
    }

    /// Persists a new order of selected values (rank = position).
    func reorderValues(_ ordered: [PersonalValue]) {
        var updated: [PersonalValue] = []
        for (i, var v) in ordered.enumerated() where v.rank != i {
            v.rank = i
            v.updatedAt = now()
            updated.append(v)
        }
        save(updated)
    }

    func saveValue(_ value: PersonalValue) {
        var v = value
        if let old = values.item(value.id) {
            if old.meaning != v.meaning && !old.meaning.isBlank {
                v.history.append(ChangeEntry(date: now(), field: "meaning", oldValue: old.meaning, newValue: v.meaning))
            }
            if old.isSelected != v.isSelected {
                v.history.append(ChangeEntry(date: now(), field: "selected", oldValue: "\(old.isSelected)", newValue: "\(v.isSelected)"))
            }
        }
        if v.isSelected && (values.item(v.id)?.isSelected != true) {
            v.rank = (selectedValues.map(\.rank).max() ?? -1) + 1
        }
        v.updatedAt = now()
        save(v)
    }

    // MARK: Strategy

    var activeLifeAreas: [LifeArea] {
        lifeAreas.items.filter { !$0.isArchived }.sorted { $0.sortIndex < $1.sortIndex }
    }

    var activeHorizons: [Horizon] {
        horizons.items.filter { !$0.isArchived }.sorted { $0.sortIndex < $1.sortIndex }
    }

    func horizon(key: String) -> Horizon? { horizons.items.first { $0.key == key } }

    func vision(for horizonID: UUID?) -> VisionEntry? {
        visions.items.first { $0.horizonID == horizonID }
    }

    func saveVision(_ entry: VisionEntry) {
        var e = entry
        if let old = visions.item(entry.id), old.statement != e.statement, !old.statement.isBlank {
            e.versions.append(TextVersion(date: old.updatedAt, text: old.statement))
        }
        e.updatedAt = now()
        save(e)
    }

    // MARK: Goals

    var openGoals: [Goal] { goals.items.filter { !$0.status.isClosed } }

    func milestones(for goalID: UUID) -> [Milestone] {
        milestones.cached("byGoal") { Dictionary(grouping: $0, by: \.goalID) }[goalID]?
            .sorted { ($0.sortIndex, $0.targetDay ?? LocalDay(year: 9999, month: 1, day: 1)) < ($1.sortIndex, $1.targetDay ?? LocalDay(year: 9999, month: 1, day: 1)) } ?? []
    }

    func children(of goalID: UUID) -> [Goal] {
        goals.items.filter { $0.parentID == goalID }.sorted { $0.sortIndex < $1.sortIndex }
    }

    func progress(of goal: Goal) -> Double {
        GoalEngine.progress(of: goal, goals: goals.items, milestones: milestones.items)
    }

    /// Saves a goal and records changes of tracked fields in its history.
    func saveGoal(_ goal: Goal) {
        var g = goal
        let date = now()
        if let old = goals.item(goal.id) {
            g.history.append(contentsOf: GoalEngine.changes(from: old, to: g, at: date))
            if g.status == .completed && old.status != .completed { g.completedAt = date }
            if g.status != .completed { g.completedAt = nil }
        } else {
            if g.sortIndex == 0 { g.sortIndex = (goals.items.map(\.sortIndex).max() ?? 0) + 1 }
            if g.status == .completed { g.completedAt = date }
            g.createdAt = date
        }
        g.updatedAt = date
        save(g)
    }

    /// Marks a goal as reviewed without changing anything else.
    func markReviewed(_ goal: Goal) {
        var g = goal
        g.lastReviewedAt = now()
        save(g)
    }

    /// Deletes a goal (undoable): removes its milestones, re-attaches child
    /// goals to the deleted goal's parent and removes dependency references.
    func deleteGoal(_ goal: Goal) {
        var refs: [(EntityKind, UUID)] = [(.goal, goal.id)]
        refs += milestones.items.filter { $0.goalID == goal.id }.map { (.milestone, $0.id) }
        for var child in children(of: goal.id) {
            child.parentID = goal.parentID
            save(child)
        }
        for var other in goals.items where other.dependsOnIDs.contains(goal.id) {
            other.dependsOnIDs.removeAll { $0 == goal.id }
            save(other)
        }
        for var item in actionItems.items where item.goalID == goal.id {
            item.goalID = nil
            save(item)
        }
        deleteRecords(refs, label: goal.title)
    }

    /// Persists a manual priority order (drag and drop).
    func reorderGoals(_ ordered: [Goal]) {
        var updated: [Goal] = []
        for (i, var g) in ordered.enumerated() where g.sortIndex != Double(i + 1) {
            g.sortIndex = Double(i + 1)
            updated.append(g)
        }
        save(updated)
    }

    func toggleMilestone(_ milestone: Milestone) {
        var m = milestone
        m.isDone.toggle()
        m.doneDay = m.isDone ? today : nil
        save(m)
    }

    // MARK: Daily plan & check-ins

    func dailyPlan(for day: LocalDay) -> DailyPlan? {
        dailyPlans.cached("byDay") { Dictionary($0.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a }) }[day]
    }

    func updateDailyPlan(for day: LocalDay, _ mutate: (inout DailyPlan) -> Void) {
        var plan = dailyPlan(for: day) ?? {
            var p = DailyPlan()
            p.day = day
            return p
        }()
        mutate(&plan)
        plan.updatedAt = now()
        save(plan)
    }

    func morning(for day: LocalDay) -> MorningCheckIn? {
        mornings.cached("byDay") { Dictionary($0.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a }) }[day]
    }

    func evening(for day: LocalDay) -> EveningCheckIn? {
        evenings.cached("byDay") { Dictionary($0.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a }) }[day]
    }

    /// Saves the morning check-in (one per day) and the day's mission and
    /// priorities. Completes the "Morgen-Check-in" habit automatically.
    func saveMorningCheckIn(_ checkIn: MorningCheckIn, mission: String, priorities: [DailyPriority]) {
        var c = checkIn
        if let existing = morning(for: c.day) {
            c.id = existing.id
            c.createdAt = existing.createdAt
        }
        c.updatedAt = now()
        save(c)
        updateDailyPlan(for: c.day) { plan in
            plan.mission = mission
            let kept = priorities.filter { !$0.text.isBlank }
            plan.priorities = Array(kept.prefix(3))
        }
        completeTemplateHabit("morningCheckIn", on: c.day)
    }

    func saveEveningCheckIn(_ checkIn: EveningCheckIn) {
        var c = checkIn
        if let existing = evening(for: c.day) {
            c.id = existing.id
            c.createdAt = existing.createdAt
        }
        c.updatedAt = now()
        save(c)
        completeTemplateHabit("eveningReflection", on: c.day)
    }

    private func completeTemplateHabit(_ key: String, on day: LocalDay) {
        for habit in habits.items where habit.templateKey == key && !habit.isArchived {
            if let log = habitLog(habitID: habit.id, day: day), HabitEngine.isCompleted(habit, log: log) { continue }
            setHabitValue(habit, day: day, value: habit.target(on: day))
        }
    }

    // MARK: Habits

    var activeHabits: [Habit] {
        habits.items.filter { !$0.isArchived }.sorted { ($0.sortIndex, $0.name) < ($1.sortIndex, $1.name) }
    }

    /// habitID → day → log (memoised).
    var habitLogIndex: [UUID: [LocalDay: HabitLog]] {
        habitLogs.cached("index") { logs in
            var result: [UUID: [LocalDay: HabitLog]] = [:]
            for log in logs { result[log.habitID, default: [:]][log.day] = log }
            return result
        }
    }

    func habitLog(habitID: UUID, day: LocalDay) -> HabitLog? { habitLogIndex[habitID]?[day] }

    func logs(for habitID: UUID) -> [LocalDay: HabitLog] { habitLogIndex[habitID] ?? [:] }

    /// Creates or updates the single log of a habit for a day.
    func setHabitValue(_ habit: Habit, day: LocalDay, value: Double, state: HabitLogState = .recorded, note: String? = nil) {
        var log = habitLog(habitID: habit.id, day: day) ?? {
            var l = HabitLog()
            l.habitID = habit.id
            l.day = day
            return l
        }()
        log.value = max(0, value)
        log.state = state
        if let note { log.note = note }
        log.loggedAt = now()
        save(log)
    }

    func removeHabitLog(habitID: UUID, day: LocalDay) {
        guard let log = habitLog(habitID: habitID, day: day) else { return }
        deleteRecords([(.habitLog, log.id)], label: "")
        clearRecentDeletion()
    }

    /// Quick toggle from the dashboard: completes the habit for the day or
    /// removes the entry if it was already complete.
    func toggleHabit(_ habit: Habit, day: LocalDay) {
        if let log = habitLog(habitID: habit.id, day: day), log.state == .skipped || HabitEngine.isCompleted(habit, log: log) {
            removeHabitLog(habitID: habit.id, day: day)
        } else {
            let value = habit.direction == .reduce ? habit.target(on: day) : habit.target(on: day)
            setHabitValue(habit, day: day, value: value)
        }
    }

    func skipHabit(_ habit: Habit, day: LocalDay, note: String = "") {
        setHabitValue(habit, day: day, value: 0, state: .skipped, note: note)
    }

    /// Saves a habit; target or schedule changes are recorded in its history
    /// so past days keep being evaluated against the target valid back then.
    func saveHabit(_ habit: Habit) {
        var h = habit
        let date = now()
        if let old = habits.item(habit.id) {
            if old.target != h.target || old.schedule != h.schedule {
                if h.targetHistory.isEmpty {
                    h.targetHistory.append(HabitTargetChange(day: old.startDay, target: old.target, schedule: old.schedule))
                }
                let day = today
                h.targetHistory.removeAll { $0.day == day }
                h.targetHistory.append(HabitTargetChange(day: day, target: h.target, schedule: h.schedule))
            }
        } else {
            h.createdAt = date
            if h.targetHistory.isEmpty {
                h.targetHistory = [HabitTargetChange(day: h.startDay, target: h.target, schedule: h.schedule)]
            }
            if h.sortIndex == 0 { h.sortIndex = (habits.items.map(\.sortIndex).max() ?? 0) + 1 }
        }
        h.updatedAt = date
        save(h)
    }

    func deleteHabit(_ habit: Habit) {
        var refs: [(EntityKind, UUID)] = [(.habit, habit.id)]
        refs += habitLogs.items.filter { $0.habitID == habit.id }.map { (.habitLog, $0.id) }
        deleteRecords(refs, label: habit.name)
    }

    func reorderHabits(_ ordered: [Habit]) {
        var updated: [Habit] = []
        for (i, var h) in ordered.enumerated() where h.sortIndex != i + 1 {
            h.sortIndex = i + 1
            updated.append(h)
        }
        save(updated)
    }

    // MARK: Character

    func assessments(for traitID: UUID) -> [TraitAssessment] {
        traitAssessments.cached("byTrait") { Dictionary(grouping: $0, by: \.traitID) }[traitID]?
            .sorted { $0.day < $1.day } ?? []
    }

    func saveAssessment(traitID: UUID, score: Int, note: String = "", day: LocalDay? = nil) {
        let d = day ?? today
        var a = assessments(for: traitID).first { $0.day == d } ?? TraitAssessment()
        a.traitID = traitID
        a.day = d
        a.score = score.clamped(1, 10)
        a.note = note
        a.createdAt = now()
        save(a)
    }

    func challengeLog(challengeID: UUID, day: LocalDay) -> ChallengeLog? {
        challengeLogs.items.first { $0.challengeID == challengeID && $0.day == day }
    }

    func setChallenge(_ challenge: Challenge, day: LocalDay, status: ChallengeStatus, reflection: String? = nil) {
        var log = challengeLog(challengeID: challenge.id, day: day) ?? ChallengeLog()
        log.challengeID = challenge.id
        log.day = day
        log.status = status
        if let reflection { log.reflection = reflection }
        log.updatedAt = now()
        save(log)
    }

    // MARK: Library

    var currentlyReading: [Book] {
        books.items.filter { $0.status == .reading }.sorted { $0.updatedAt > $1.updatedAt }
    }

    func notes(for bookID: UUID) -> [BookNote] {
        bookNotes.items.filter { $0.bookID == bookID }.sorted { ($0.page ?? 0, $0.createdAt) < ($1.page ?? 0, $1.createdAt) }
    }

    func sessions(for bookID: UUID) -> [ReadingSession] {
        readingSessions.cached("byBook") { Dictionary(grouping: $0, by: \.bookID) }[bookID]?
            .sorted { ($0.day, $0.createdAt) < ($1.day, $1.createdAt) } ?? []
    }

    func saveBook(_ book: Book) {
        var b = book
        let date = now()
        if books.item(b.id) == nil { b.createdAt = date }
        if b.status == .reading && b.startDay == nil { b.startDay = today }
        if b.status == .finished && b.finishDay == nil { b.finishDay = today }
        b.updatedAt = date
        save(b)
    }

    /// Records a reading session and advances the book. Returns the updated
    /// book and whether the end of the book was reached.
    @discardableResult
    func addReadingSession(_ session: ReadingSession) -> (book: Book?, reachedEnd: Bool) {
        var s = session
        guard var book = books.item(s.bookID) else { return (nil, false) }
        s.createdAt = now()
        let isAudio = book.format == .audiobook
        let previous = isAudio ? book.audioMinutesCurrent : book.currentPage
        var position = previous
        if let end = s.endPosition {
            position = end
            if s.pagesRead == 0 && !isAudio { s.pagesRead = max(0, end - previous) }
        } else if !isAudio {
            position = previous + s.pagesRead
            s.endPosition = position
        } else {
            position = previous + s.minutes
            s.endPosition = position
        }
        let total = isAudio ? book.audioMinutesTotal : book.pageCount
        if let total, total > 0 { position = min(position, total) }
        if isAudio { book.audioMinutesCurrent = max(0, position) } else { book.currentPage = max(0, position) }
        if [.wishlist, .next, .paused, .reread].contains(book.status) { book.status = .reading }
        if book.startDay == nil { book.startDay = s.day }
        book.updatedAt = now()
        save(s)
        save(book)
        let reachedEnd = total.map { $0 > 0 && position >= $0 } ?? false
        return (book, reachedEnd)
    }

    func finishBook(_ book: Book, day: LocalDay? = nil) {
        var b = book
        b.status = .finished
        b.finishDay = day ?? today
        if let total = b.pageCount, b.format != .audiobook { b.currentPage = total }
        if let total = b.audioMinutesTotal, b.format == .audiobook { b.audioMinutesCurrent = total }
        b.updatedAt = now()
        save(b)
    }

    func deleteBook(_ book: Book) {
        var refs: [(EntityKind, UUID)] = [(.book, book.id)]
        refs += bookNotes.items.filter { $0.bookID == book.id }.map { (.bookNote, $0.id) }
        refs += readingSessions.items.filter { $0.bookID == book.id }.map { (.readingSession, $0.id) }
        deleteRecords(refs, label: book.title)
    }

    // MARK: Knowledge

    func knowledgeDue(on day: LocalDay) -> [KnowledgeEntry] {
        knowledge.items.filter { entry in
            guard let next = entry.nextReviewDay else { return false }
            return next <= day
        }.sorted { ($0.nextReviewDay ?? day) < ($1.nextReviewDay ?? day) }
    }

    func markKnowledgeReviewed(_ entry: KnowledgeEntry) {
        var e = entry
        e.lastReviewedDay = today
        e.nextReviewDay = e.reviewInterval.next(after: today)
        e.updatedAt = now()
        save(e)
    }

    func saveKnowledge(_ entry: KnowledgeEntry) {
        var e = entry
        if knowledge.item(e.id) == nil {
            e.createdAt = now()
            if e.nextReviewDay == nil { e.nextReviewDay = e.reviewInterval.next(after: today) }
        } else if let old = knowledge.item(e.id), old.reviewInterval != e.reviewInterval {
            e.nextReviewDay = e.reviewInterval.next(after: today)
        }
        e.tags = Array(Set(e.tags.map { $0.trimmed }.filter { !$0.isEmpty })).sorted()
        e.updatedAt = now()
        save(e)
    }

    /// All tags used in knowledge and journal entries.
    var allTags: [String] {
        Array(Set(knowledge.items.flatMap(\.tags) + journal.items.flatMap(\.tags))).sorted()
    }

    // MARK: Reviews

    func review(kind: ReviewKind, periodStart: LocalDay) -> Review? {
        reviews.items.first { $0.kind == kind && $0.periodStart == periodStart }
    }

    func saveReview(_ review: Review) {
        var r = review
        if let existing = self.review(kind: r.kind, periodStart: r.periodStart), existing.id != r.id {
            r.id = existing.id
            r.createdAt = existing.createdAt
        }
        r.updatedAt = now()
        save(r)
    }

    // MARK: Programme

    var activeProgramme: TransformationProgramme? {
        programmes.items.filter { $0.status == .active || $0.status == .paused }.max { $0.createdAt < $1.createdAt }
    }

    var latestProgramme: TransformationProgramme? {
        programmes.items.max { $0.createdAt < $1.createdAt }
    }

    func startProgramme(on day: LocalDay? = nil) {
        if var current = activeProgramme {
            current.status = .cancelled
            current.updatedAt = now()
            save(current)
        }
        var p = TransformationProgramme()
        p.startDay = day ?? today
        p.createdAt = now()
        p.updatedAt = now()
        save(p)
    }

    func pauseProgramme() {
        guard var p = activeProgramme, p.status == .active else { return }
        p.status = .paused
        p.pauseStartDay = today
        p.updatedAt = now()
        save(p)
    }

    func resumeProgramme() {
        guard var p = activeProgramme, p.status == .paused else { return }
        if let start = p.pauseStartDay { p.pausedDays += max(0, start.days(until: today)) }
        p.pauseStartDay = nil
        p.status = .active
        p.updatedAt = now()
        save(p)
    }

    func toggleProgrammeTask(_ key: String) {
        guard var p = activeProgramme ?? latestProgramme else { return }
        if p.completedTaskKeys.contains(key) {
            p.completedTaskKeys.removeAll { $0 == key }
        } else {
            p.completedTaskKeys.append(key)
        }
        p.updatedAt = now()
        save(p)
    }

    // MARK: Competencies

    func saveCompetency(_ competency: Competency) {
        var c = competency
        if let old = competencies.item(c.id), old.currentLevel != c.currentLevel {
            c.history.removeAll { $0.day == today }
            c.history.append(LevelChange(day: today, level: c.currentLevel))
        } else if competencies.item(c.id) == nil && c.currentLevel > 0 && c.history.isEmpty {
            c.history.append(LevelChange(day: today, level: c.currentLevel))
        }
        save(c)
    }

    // MARK: Sample data

    func removeSampleData() {
        let ids = Set(settings.sampleRecordIDs)
        deleteRecords(ids: ids)
        clearRecentDeletion()
        updateSettings { $0.sampleRecordIDs = [] }
    }
}
