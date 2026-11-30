import Foundation

public struct MentorInsight: Identifiable, Hashable, Sendable {
    public enum Tone: String, Sendable { case observation, acknowledgement, suggestion, caution }
    /// Stable rule key.
    public let id: String
    /// Philosophically inspired perspective – not a quote or simulation of a historical person.
    public let perspective: Pillar
    public let tone: Tone
    public let title: String
    public let message: String
    /// The data the insight is based on (shown for transparency).
    public let evidence: String
    public let link: DeepLink?
}

/// Rule-based personal mentor. Works fully offline, uses only recorded data,
/// never invents facts. Each rule documents its evidence.
@MainActor
public enum MentorEngine {

    private static func t(_ de: String, _ en: String) -> String { L(de, en).text }

    public static func insights(_ store: PothosStore) -> [MentorInsight] {
        let today = store.today
        var result: [MentorInsight] = []
        let open = store.goals.items.filter { $0.status.isOpen }

        // 1. Goals without a concrete next step.
        let withoutNext = open.filter { !$0.hasNextAction && $0.type != .vision }
        if open.count >= 3 && Double(withoutNext.count) / Double(open.count) >= 0.5 {
            result.append(.init(id: "goals.nextAction", perspective: .alexander, tone: .suggestion,
                                title: t("Vision braucht einen nächsten Schritt", "Vision needs a next step"),
                                message: t("Du hast dir viele Ziele gesetzt, aber nur für wenige einen konkreten nächsten Schritt definiert. Eine große Absicht wird erst durch die nächste kleine Handlung real.",
                                           "You have set many goals but defined a concrete next step for only a few. A great intention becomes real through the next small action."),
                                evidence: t("\(withoutNext.count) von \(open.count) aktiven Zielen ohne nächsten Schritt.", "\(withoutNext.count) of \(open.count) active goals without a next step."),
                                link: .strategy))
        }

        // 2. Too many high-priority goals.
        let limit = store.settings.maxHighPriorityGoals
        let high = GoalEngine.highPriorityOpenGoals(store.goals.items)
        if high.count > limit {
            result.append(.init(id: "goals.overload", perspective: .machiavelli, tone: .caution,
                                title: t("Konzentration der Kräfte", "Concentration of force"),
                                message: t("Du verfolgst gleichzeitig mehr hoch priorisierte Ziele als dein selbst gesetztes Limit. Wer alles verteidigt, verteidigt nichts. Welche Ziele könnten bewusst warten?",
                                           "You are pursuing more high-priority goals than your own limit. Whoever defends everything defends nothing. Which goals could consciously wait?"),
                                evidence: t("\(high.count) Ziele mit Priorität 4–5, Limit \(limit).", "\(high.count) goals with priority 4–5, limit \(limit)."),
                                link: .strategy))
        }

        // 3. Long-term goals not reviewed for 30 days.
        let cal = store.calendar
        let stale = open.filter { g in
            let isLong = g.horizonID.flatMap { store.horizons.item($0) }?.isLongTerm ?? false
            let last = [g.lastReviewedAt, Optional(g.updatedAt)].compactMap { $0 }.max() ?? g.createdAt
            return isLong && LocalDay(last, calendar: cal).days(until: today) >= 30
        }
        if let g = stale.first {
            result.append(.init(id: "goals.stale", perspective: .alexander, tone: .observation,
                                title: t("Langfristiges Ziel im Blick behalten", "Keep long-term goals in sight"),
                                message: t("Dein langfristiges Ziel „\(g.title)“ wurde seit mindestens 30 Tagen nicht überprüft.",
                                           "Your long-term goal “\(g.title)” has not been reviewed for at least 30 days."),
                                evidence: t("\(stale.count) langfristige(s) Ziel(e) ohne Überprüfung seit ≥ 30 Tagen.", "\(stale.count) long-term goal(s) without review for ≥ 30 days."),
                                link: .goal(g.id)))
        }

        // 4. Overdue goals.
        let overdue = open.filter { g in g.targetDay.map { $0 < today } ?? false }
        if !overdue.isEmpty {
            result.append(.init(id: "goals.overdue", perspective: .aurelius, tone: .observation,
                                title: t("Fristen ehrlich prüfen", "Review deadlines honestly"),
                                message: t("Einige Ziele haben ihr Zieldatum überschritten. Passe Datum, Umfang oder Status bewusst an – eine korrigierte Planung ist kein Versagen, sondern Urteilskraft.",
                                           "Some goals have passed their target date. Consciously adjust date, scope or status – a corrected plan is not failure but judgement."),
                                evidence: t("\(overdue.count) überfällige(s) Ziel(e).", "\(overdue.count) overdue goal(s)."), link: .strategy))
        }

        // 5. Reading trend (last 14 vs previous 14 days).
        let recent = DayRange.last(14, endingOn: today)
        let previous = DayRange.last(14, endingOn: today.adding(days: -14))
        let mRecent = store.readingSessions.items.filter { recent.contains($0.day) }.reduce(0) { $0 + $1.minutes }
        let mPrev = store.readingSessions.items.filter { previous.contains($0.day) }.reduce(0) { $0 + $1.minutes }
        if mPrev >= 30 && Double(mRecent) >= Double(mPrev) * 1.25 {
            result.append(.init(id: "reading.up", perspective: .aristotle, tone: .acknowledgement,
                                title: t("Deine Lesefrequenz steigt", "Your reading frequency is rising"),
                                message: t("Deine Lesezeit ist in den vergangenen zwei Wochen gestiegen. Halte fest, welche Idee du daraus in Handlung übersetzen willst.",
                                           "Your reading time has increased over the past two weeks. Note which idea you want to translate into action."),
                                evidence: t("\(mRecent) Min. (14 Tage) gegenüber \(mPrev) Min. (davor).", "\(mRecent) min (14 days) vs. \(mPrev) min (before)."),
                                link: .library))
        } else if mPrev >= 60 && Double(mRecent) <= Double(mPrev) * 0.5 {
            result.append(.init(id: "reading.down", perspective: .aristotle, tone: .observation,
                                title: t("Weniger Lesezeit", "Less reading time"),
                                message: t("Deine Lesezeit ist zuletzt deutlich gesunken. Vielleicht genügen schon 15 ruhige Minuten am Abend, um wieder anzuknüpfen.",
                                           "Your reading time has dropped noticeably. Perhaps 15 quiet minutes in the evening are enough to reconnect."),
                                evidence: t("\(mRecent) Min. (14 Tage) gegenüber \(mPrev) Min. (davor).", "\(mRecent) min (14 days) vs. \(mPrev) min (before)."),
                                link: .library))
        }

        // 6. Insights without derived actions.
        let window = DayRange.last(30, endingOn: today)
        let newInsights = store.knowledge.items.filter { window.contains(LocalDay($0.createdAt, calendar: cal)) }
        let withoutAction = newInsights.filter { $0.derivedIDs.isEmpty }
        if withoutAction.count >= 3 && withoutAction.count == newInsights.count {
            result.append(.init(id: "knowledge.action", perspective: .aristotle, tone: .suggestion,
                                title: t("Von Wissen zu Handlung", "From knowledge to action"),
                                message: t("Du hast mehrere neue Erkenntnisse dokumentiert, aber bisher keine konkrete Handlung daraus abgeleitet. Wähle eine aus und mache daraus eine Aufgabe oder Gewohnheit.",
                                           "You documented several new insights but have not derived a concrete action yet. Pick one and turn it into a task or habit."),
                                evidence: t("\(withoutAction.count) Erkenntnisse in 30 Tagen, keine abgeleitete Handlung.", "\(withoutAction.count) insights in 30 days, no derived action."),
                                link: .library))
        }

        // 7. Weekly capacity: open tasks due this week vs. completed per week.
        let fw = store.settings.firstWeekday
        let week = DayRange.week(containing: today, firstWeekday: fw)
        let dueThisWeek = store.actionItems.items.filter { !$0.isDone && ($0.dueDay.map { week.contains($0) } ?? false) }.count
        let past = (1...4).map { DayRange.week(containing: today.adding(days: -7 * $0), firstWeekday: fw) }
        let donePast = store.actionItems.items.filter { item in
            guard item.isDone, let d = item.doneAt else { return false }
            return past.contains { $0.contains(LocalDay(d, calendar: cal)) }
        }.count
        let average = Double(donePast) / 4
        if donePast >= 4 && Double(dueThisWeek) > average * 1.3 {
            result.append(.init(id: "capacity.week", perspective: .machiavelli, tone: .caution,
                                title: t("Kapazität realistisch planen", "Plan capacity realistically"),
                                message: t("Deine aktuelle Wochenplanung enthält mehr Verpflichtungen als deine bisher dokumentierte durchschnittliche Kapazität. Priorisiere bewusst, bevor die Woche für dich entscheidet.",
                                           "Your current weekly plan contains more commitments than your documented average capacity. Prioritise consciously before the week decides for you."),
                                evidence: t("\(dueThisWeek) fällige Aufgaben; Ø \(NumberText.format(average, maxFraction: 1)) erledigt pro Woche (4 Wochen).",
                                            "\(dueThisWeek) tasks due; avg \(NumberText.format(average, maxFraction: 1)) completed per week (4 weeks)."),
                                link: .today))
        }

        // 8. Area imbalance.
        let byArea = Dictionary(grouping: open.compactMap(\.lifeAreaID), by: { $0 })
        if open.count >= 4, let top = byArea.max(by: { $0.value.count < $1.value.count }),
           Double(top.value.count) / Double(open.count) > 0.5, let area = store.lifeAreas.item(top.key) {
            let list = top.value
            result.append(.init(id: "areas.balance", perspective: .aurelius, tone: .observation,
                                title: t("Balance der Lebensbereiche", "Balance of life areas"),
                                message: t("Du investierst aktuell viel in den Bereich „\(area.name)“. Möchtest du auch deine anderen Lebensbereiche überprüfen?",
                                           "You are currently investing heavily in “\(area.name)”. Would you like to review your other life areas as well?"),
                                evidence: t("\(list.count) von \(open.count) aktiven Zielen in „\(area.name)“.", "\(list.count) of \(open.count) active goals in “\(area.name)”."),
                                link: .strategy))
        }

        // 9. Decisions due for review.
        let dueDecisions = store.decisions.items.filter { d in d.review == nil && (d.reviewDay.map { $0 <= today } ?? false) }
        if let d = dueDecisions.first {
            result.append(.init(id: "decisions.review", perspective: .machiavelli, tone: .suggestion,
                                title: t("Entscheidung überprüfen", "Review a decision"),
                                message: t("Für „\(d.title)“ ist das Review-Datum erreicht. Trenne beim Rückblick die Qualität der Entscheidung von ihrem Ergebnis.",
                                           "The review date for “\(d.title)” has been reached. When looking back, separate the quality of the decision from its outcome."),
                                evidence: t("\(dueDecisions.count) Entscheidung(en) mit fälligem Review.", "\(dueDecisions.count) decision(s) due for review."),
                                link: .decision(d.id)))
        }

        // 10. Low energy pattern → recovery as part of discipline (no diagnosis).
        let last7 = DayRange.last(7, endingOn: today)
        let energies = store.mornings.items.filter { last7.contains($0.day) }.compactMap(\.energy)
        if energies.count >= 4 {
            let avg = Double(energies.reduce(0, +)) / Double(energies.count)
            if avg < 4 {
                result.append(.init(id: "energy.low", perspective: .aurelius, tone: .observation,
                                    title: t("Regeneration ist Teil der Disziplin", "Recovery is part of discipline"),
                                    message: t("Deine selbst eingeschätzte Energie war in den letzten Tagen niedrig. Plane bewusst Erholung ein – nachhaltige Leistungsfähigkeit braucht Pausen. (Keine medizinische Einschätzung.)",
                                               "Your self-rated energy has been low over recent days. Plan recovery deliberately – sustainable performance needs breaks. (Not a medical assessment.)"),
                                    evidence: t("Ø Energie \(NumberText.format(avg, maxFraction: 1))/10 an \(energies.count) Tagen.", "Avg energy \(NumberText.format(avg, maxFraction: 1))/10 on \(energies.count) days."),
                                    link: .habits))
            }
        }

        // 11. Habit with low completion → adjust the target (golden mean).
        let range30 = DayRange.last(30, endingOn: today.adding(days: -1))
        for habit in store.activeHabits {
            let s = HabitEngine.stats(habit, range: range30, today: today, logs: store.logs(for: habit.id), pauses: store.pauses.items, firstWeekday: fw)
            if s.due >= 10, let rate = s.rate, rate < 0.4 {
                result.append(.init(id: "habit.low.\(habit.id.uuidString)", perspective: .aristotle, tone: .suggestion,
                                    title: t("Das rechte Maß finden", "Find the right measure"),
                                    message: t("„\(habit.name)“ gelingt derzeit selten. Ein kleineres, verlässlich erreichbares Ziel kann wirksamer sein als ein ambitioniertes, das du selten erfüllst.",
                                               "“\(habit.name)” rarely succeeds at the moment. A smaller, reliably achievable target can be more effective than an ambitious one you seldom meet."),
                                    evidence: t("\(s.completed) von \(s.due) fälligen Einheiten in 30 Tagen.", "\(s.completed) of \(s.due) due units in 30 days."),
                                    link: .habits))
                break
            }
        }

        // 12. Weekly review missing for two weeks.
        let lastWeekly = store.reviews.items.filter { $0.kind == .weekly && $0.completedAt != nil }.map(\.periodEnd).max()
        let hasHistory = (AnalyticsEngine.earliestDay(store).map { $0.days(until: today) } ?? 0) >= 14
        if hasHistory && (lastWeekly.map { $0.days(until: today) >= 14 } ?? true) {
            result.append(.init(id: "review.weekly", perspective: .machiavelli, tone: .suggestion,
                                title: t("Strategie braucht Rückblick", "Strategy needs review"),
                                message: t("Seit mindestens zwei Wochen gab es kein Wochenreview. Zwanzig Minuten Rückblick schützen vor Monaten in die falsche Richtung.",
                                           "There has been no weekly review for at least two weeks. Twenty minutes of review protect against months in the wrong direction."),
                                evidence: lastWeekly.map { t("Letztes Wochenreview bis \($0.string).", "Last weekly review until \($0.string).") } ?? t("Noch kein Wochenreview.", "No weekly review yet."),
                                link: .review(.weekly)))
        }

        // 13. Consistent reflection → acknowledgement.
        let checkIns = store.mornings.items.filter { last7.contains($0.day) }.count + store.evenings.items.filter { last7.contains($0.day) }.count
        if checkIns >= 12 {
            result.append(.init(id: "reflection.consistent", perspective: .aurelius, tone: .acknowledgement,
                                title: t("Verlässlichkeit gegenüber dir selbst", "Reliability towards yourself"),
                                message: t("Du hast deine Rituale in den letzten sieben Tagen fast lückenlos gepflegt. Verlässlichkeit gegenüber dir selbst ist die Grundlage jeder weiteren Disziplin.",
                                           "You kept your rituals almost without gaps over the last seven days. Reliability towards yourself is the foundation of every further discipline."),
                                evidence: t("\(checkIns) von 14 möglichen Check-ins.", "\(checkIns) of 14 possible check-ins."), link: nil))
        }

        return result
    }
}

// MARK: - Challenges

@MainActor
public enum ChallengeEngine {
    /// Deterministic suggestion for a day (or the week, if weekly).
    /// Prefers categories whose traits show the largest gap between the
    /// latest self-assessment and the personal target; avoids challenges
    /// declined in the last 14 or completed in the last 30 days.
    public static func suggestion(_ store: PothosStore, day: LocalDay) -> Challenge? {
        let frequency = store.settings.challengeFrequency
        guard frequency != .off else { return nil }
        let anchor = frequency == .weekly ? day.startOfWeek(firstWeekday: store.settings.firstWeekday) : day
        let candidates = store.challenges.items.filter { c in
            guard !c.isArchived else { return false }
            let logs = store.challengeLogs.items.filter { $0.challengeID == c.id }
            if logs.contains(where: { $0.status == .declined && $0.day.days(until: anchor) < 14 && $0.day != anchor }) { return false }
            if logs.contains(where: { $0.status == .completed && $0.day.days(until: anchor) < 30 && $0.day != anchor }) { return false }
            return true
        }
        guard !candidates.isEmpty else { return nil }
        // Category weights from trait gaps.
        var gap: [ChallengeCategory: Double] = [:]
        for c in candidates {
            var g = 1.0
            for key in c.traitKeys {
                guard let trait = store.traits.items.first(where: { $0.key == key }), let target = trait.targetScore,
                      let current = store.assessments(for: trait.id).last?.score else { continue }
                g = max(g, 1 + Double(max(0, target - current)))
            }
            gap[c.category] = max(gap[c.category] ?? 1, g)
        }
        let maxGap = gap.values.max() ?? 1
        let focus = candidates.filter { (gap[$0.category] ?? 1) >= maxGap - 0.5 }
        let pool = (focus.isEmpty ? candidates : focus).sorted { $0.title < $1.title }
        let index = Int(StableHash.fnv1a(anchor.string) % UInt64(pool.count))
        return pool[index]
    }
}
