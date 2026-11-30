import Foundation

/// Health indicators of a goal (never changes the goal itself).
public struct GoalHealth: Equatable, Sendable {
    public var progress: Double
    /// Expected progress by today based on start and target day.
    public var expectedProgress: Double?
    public var isOverdue = false
    public var isAtRisk = false
    public var lacksNextAction = false
    public var isBlocked = false
    /// A status the user might want to set (suggestion only).
    public var suggestedStatus: GoalStatus?
}

public struct PriorityBreakdown: Equatable, Sendable {
    public struct Component: Equatable, Sendable, Identifiable {
        public var id: String { key }
        public let key: String
        public let label: String
        public let rawValue: Int
        public let normalized: Double
        public let weight: Double
    }
    public var score: Double
    public var components: [Component]
}

public struct GoalNode: Identifiable, Sendable {
    public let goal: Goal
    public let depth: Int
    public var id: UUID { goal.id }
}

/// Pure goal logic: progress, hierarchy, dependencies, scoring and warnings.
public enum GoalEngine {

    /// Progress 0…1. Order of evidence: completed status → numeric target →
    /// milestones → sub-goals (average) → manual progress.
    public static func progress(of goal: Goal, goals: [Goal], milestones: [Milestone]) -> Double {
        var visited = Set<UUID>()
        let childrenIndex = Dictionary(grouping: goals.filter { $0.parentID != nil }, by: { $0.parentID! })
        let milestoneIndex = Dictionary(grouping: milestones, by: \.goalID)
        return progress(goal, childrenIndex: childrenIndex, milestoneIndex: milestoneIndex, visited: &visited)
    }

    private static func progress(_ goal: Goal, childrenIndex: [UUID: [Goal]], milestoneIndex: [UUID: [Milestone]],
                                 visited: inout Set<UUID>) -> Double {
        if goal.status == .completed { return 1 }
        guard !visited.contains(goal.id) else { return goal.manualProgress.clamped(0, 1) }
        visited.insert(goal.id)
        if let numeric = numericProgress(goal) { return numeric }
        let ms = milestoneIndex[goal.id] ?? []
        if !ms.isEmpty {
            return Double(ms.filter(\.isDone).count) / Double(ms.count)
        }
        let children = (childrenIndex[goal.id] ?? []).filter { $0.status != .discarded }
        if !children.isEmpty {
            let sum = children.reduce(0.0) { $0 + progress($1, childrenIndex: childrenIndex, milestoneIndex: milestoneIndex, visited: &visited) }
            return sum / Double(children.count)
        }
        return goal.manualProgress.clamped(0, 1)
    }

    /// Numeric progress between baseline and target; works for decreasing
    /// targets (e.g. body weight) as well.
    public static func numericProgress(_ goal: Goal) -> Double? {
        guard let target = goal.targetValue else { return nil }
        let baseline = goal.baselineValue ?? 0
        let current = goal.currentValue ?? baseline
        let span = target - baseline
        guard span != 0 else { return current == target ? 1 : 0 }
        return ((current - baseline) / span).clamped(0, 1)
    }

    public static func health(of goal: Goal, progress: Double, today: LocalDay, goals: [Goal]) -> GoalHealth {
        var h = GoalHealth(progress: progress)
        let open = goal.status.isOpen
        if let start = goal.startDay ?? Optional(LocalDay(goal.createdAt)), let target = goal.targetDay, target > start {
            let total = Double(start.days(until: target))
            let elapsed = Double(start.days(until: today)).clamped(0, total)
            h.expectedProgress = elapsed / total
        }
        if let target = goal.targetDay, open || goal.status == .planned, target < today, progress < 1 {
            h.isOverdue = true
        }
        if open, let expected = h.expectedProgress, expected - progress > 0.2, progress < 1 {
            h.isAtRisk = true
        }
        h.lacksNextAction = open && !goal.hasNextAction && goal.type != .vision
        h.isBlocked = !goal.dependsOnIDs.isEmpty && goal.dependsOnIDs.contains { id in
            goals.first { $0.id == id }.map { $0.status != .completed } ?? false
        }
        if h.isOverdue && goal.status != .delayed { h.suggestedStatus = .delayed }
        else if h.isAtRisk && goal.status != .atRisk { h.suggestedStatus = .atRisk }
        else if open, let expected = h.expectedProgress, progress >= expected, goal.status == .atRisk || goal.status == .delayed {
            h.suggestedStatus = .onTrack
        }
        return h
    }

    // MARK: History

    /// Field-level differences between two versions of a goal.
    public static func changes(from old: Goal, to new: Goal, at date: Date) -> [ChangeEntry] {
        var result: [ChangeEntry] = []
        func track(_ field: String, _ a: String, _ b: String) {
            if a != b { result.append(ChangeEntry(date: date, field: field, oldValue: a, newValue: b)) }
        }
        func num(_ v: Double?) -> String { v.map { NumberText.format($0) } ?? "–" }
        track("title", old.title, new.title)
        track("status", old.status.label, new.status.label)
        track("priority", "\(old.priority)", "\(new.priority)")
        track("targetDay", old.targetDay?.string ?? "–", new.targetDay?.string ?? "–")
        track("currentValue", num(old.currentValue), num(new.currentValue))
        track("targetValue", num(old.targetValue), num(new.targetValue))
        track("manualProgress", NumberText.percent(old.manualProgress), NumberText.percent(new.manualProgress))
        track("nextAction", old.nextAction, new.nextAction)
        track("successCriterion", old.successCriterion, new.successCriterion)
        track("parent", old.parentID?.uuidString ?? "–", new.parentID?.uuidString ?? "–")
        return result
    }

    public static func fieldLabel(_ field: String) -> String {
        let map: [String: L] = [
            "title": L("Titel", "Title"), "status": L("Status", "Status"), "priority": L("Priorität", "Priority"),
            "targetDay": L("Zieldatum", "Target date"), "currentValue": L("Aktueller Wert", "Current value"),
            "targetValue": L("Zielwert", "Target value"), "manualProgress": L("Fortschritt", "Progress"),
            "nextAction": L("Nächster Schritt", "Next action"), "successCriterion": L("Erfolgskriterium", "Success criterion"),
            "parent": L("Übergeordnetes Ziel", "Parent goal")
        ]
        return map[field]?.text ?? field
    }

    // MARK: Hierarchy

    /// Chain from the root down to (excluding) the goal. Cycle-safe.
    public static func ancestors(of goal: Goal, in goals: [Goal]) -> [Goal] {
        let byID = Dictionary(goals.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var chain: [Goal] = []
        var seen: Set<UUID> = [goal.id]
        var current = goal.parentID
        while let id = current, let parent = byID[id], !seen.contains(id) {
            chain.insert(parent, at: 0)
            seen.insert(id)
            current = parent.parentID
        }
        return chain
    }

    /// True if setting `newParentID` as parent of `goalID` would create a cycle.
    public static func wouldCreateCycle(goalID: UUID, newParentID: UUID?, in goals: [Goal]) -> Bool {
        guard let newParentID else { return false }
        if newParentID == goalID { return true }
        let byID = Dictionary(goals.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var seen = Set<UUID>()
        var current: UUID? = newParentID
        while let id = current {
            if id == goalID { return true }
            if seen.contains(id) { return false }
            seen.insert(id)
            current = byID[id]?.parentID
        }
        return false
    }

    /// True if adding `dependencyID` to `goalID`'s dependencies creates a cycle.
    public static func wouldCreateDependencyCycle(goalID: UUID, dependencyID: UUID, in goals: [Goal]) -> Bool {
        if goalID == dependencyID { return true }
        let byID = Dictionary(goals.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var stack = [dependencyID]
        var seen = Set<UUID>()
        while let id = stack.popLast() {
            if id == goalID { return true }
            guard seen.insert(id).inserted else { continue }
            stack.append(contentsOf: byID[id]?.dependsOnIDs ?? [])
        }
        return false
    }

    /// Depth-first tree (roots first) for the strategic roadmap.
    public static func tree(_ goals: [Goal], horizons: [Horizon] = []) -> [GoalNode] {
        let ids = Set(goals.map(\.id))
        let horizonOrder = Dictionary(horizons.map { ($0.id, $0.sortIndex) }, uniquingKeysWith: { a, _ in a })
        func order(_ a: Goal, _ b: Goal) -> Bool {
            let ha = a.horizonID.flatMap { horizonOrder[$0] } ?? Int.max
            let hb = b.horizonID.flatMap { horizonOrder[$0] } ?? Int.max
            return (ha, a.sortIndex, a.title) < (hb, b.sortIndex, b.title)
        }
        let childrenIndex = Dictionary(grouping: goals.filter { $0.parentID != nil && ids.contains($0.parentID!) }, by: { $0.parentID! })
        let roots = goals.filter { $0.parentID == nil || !ids.contains($0.parentID!) }.sorted(by: order)
        var result: [GoalNode] = []
        var seen = Set<UUID>()
        func visit(_ g: Goal, depth: Int) {
            guard seen.insert(g.id).inserted else { return }
            result.append(GoalNode(goal: g, depth: depth))
            for c in (childrenIndex[g.id] ?? []).sorted(by: order) { visit(c, depth: depth + 1) }
        }
        roots.forEach { visit($0, depth: 0) }
        // Goals only reachable through a cycle are appended as roots.
        for g in goals.sorted(by: order) where !seen.contains(g.id) { visit(g, depth: 0) }
        return result
    }

    // MARK: Prioritisation

    /// Transparent weighted score 0…100. Effort counts inversely.
    public static func priorityScore(_ goal: Goal, weights: PriorityWeights) -> PriorityBreakdown {
        func norm(_ v: Int) -> Double { Double(v.clamped(1, 5) - 1) / 4 }
        let s = goal.scores
        let parts: [PriorityBreakdown.Component] = [
            .init(key: "strategicRelevance", label: L("Strategische Relevanz", "Strategic relevance").text, rawValue: goal.strategicRelevance, normalized: norm(goal.strategicRelevance), weight: weights.strategicRelevance),
            .init(key: "longTermBenefit", label: L("Langfristiger Nutzen", "Long-term benefit").text, rawValue: s.longTermBenefit, normalized: norm(s.longTermBenefit), weight: weights.longTermBenefit),
            .init(key: "personalImportance", label: L("Persönliche Bedeutung", "Personal importance").text, rawValue: s.personalImportance, normalized: norm(s.personalImportance), weight: weights.personalImportance),
            .init(key: "urgency", label: L("Dringlichkeit", "Urgency").text, rawValue: s.urgency, normalized: norm(s.urgency), weight: weights.urgency),
            .init(key: "crossAreaImpact", label: L("Wirkung auf andere Lebensbereiche", "Impact on other life areas").text, rawValue: s.crossAreaImpact, normalized: norm(s.crossAreaImpact), weight: weights.crossAreaImpact),
            .init(key: "feasibility", label: L("Realisierbarkeit", "Feasibility").text, rawValue: s.feasibility, normalized: norm(s.feasibility), weight: weights.feasibility),
            .init(key: "effort", label: L("Geringer Aufwand", "Low effort").text, rawValue: goal.effort, normalized: 1 - norm(goal.effort), weight: weights.effort)
        ]
        let totalWeight = parts.reduce(0) { $0 + max(0, $1.weight) }
        let score = totalWeight > 0 ? parts.reduce(0) { $0 + $1.normalized * max(0, $1.weight) } / totalWeight * 100 : 0
        return PriorityBreakdown(score: score, components: parts)
    }

    /// Suggested order by score (suggestion only – never applied automatically).
    public static func suggestedOrder(_ goals: [Goal], weights: PriorityWeights) -> [(goal: Goal, score: Double)] {
        goals.map { ($0, priorityScore($0, weights: weights).score) }.sorted { $0.1 > $1.1 }
    }

    public static func highPriorityOpenGoals(_ goals: [Goal]) -> [Goal] {
        goals.filter { $0.status.isOpen && $0.priority >= 4 }
    }

    public static func isOverloaded(_ goals: [Goal], limit: Int) -> Bool {
        highPriorityOpenGoals(goals).count > limit
    }

    /// The most strategically relevant next action across open goals.
    public static func nextStrategicAction(goals: [Goal], weights: PriorityWeights, today: LocalDay) -> Goal? {
        let candidates = goals.filter { $0.status.isOpen && $0.hasNextAction }
        return candidates.max { a, b in
            let sa = priorityScore(a, weights: weights).score + Double(a.priority) * 5 + deadlineBoost(a, today)
            let sb = priorityScore(b, weights: weights).score + Double(b.priority) * 5 + deadlineBoost(b, today)
            return sa < sb
        }
    }

    private static func deadlineBoost(_ g: Goal, _ today: LocalDay) -> Double {
        guard let t = g.targetDay else { return 0 }
        let days = today.days(until: t)
        if days < 0 { return 15 }
        if days <= 14 { return 10 }
        if days <= 60 { return 5 }
        return 0
    }

    // MARK: Filters

    public enum Filter: String, CaseIterable, Sendable {
        case all, open, overdue, atRisk, noNextAction, archive
    }

    public static func apply(_ filter: Filter, goals: [Goal], milestones: [Milestone], today: LocalDay) -> [Goal] {
        switch filter {
        case .all: return goals.filter { !$0.status.isClosed }
        case .open: return goals.filter { $0.status.isOpen }
        case .archive: return goals.filter { $0.status.isClosed }
        case .overdue, .atRisk, .noNextAction:
            return goals.filter { g in
                let p = progress(of: g, goals: goals, milestones: milestones)
                let h = health(of: g, progress: p, today: today, goals: goals)
                switch filter {
                case .overdue: return h.isOverdue
                case .atRisk: return h.isAtRisk || g.status == .atRisk
                default: return h.lacksNextAction
                }
            }
        }
    }

    /// Upcoming open milestones within `days`.
    public static func upcomingMilestones(_ milestones: [Milestone], goals: [Goal], today: LocalDay, days: Int = 21) -> [Milestone] {
        let openGoalIDs = Set(goals.filter { !$0.status.isClosed }.map(\.id))
        return milestones.filter { m in
            guard !m.isDone, openGoalIDs.contains(m.goalID), let t = m.targetDay else { return false }
            return t <= today.adding(days: days)
        }.sorted { ($0.targetDay ?? today) < ($1.targetDay ?? today) }
    }
}
