import Foundation

/// A reflective question. Answers are stored as `[key: text]`.
public struct Question: Identifiable, Hashable, Sendable {
    public let key: String
    public let prompt: L
    public let hint: L?
    /// Included in the short version of a ritual.
    public let isShort: Bool
    public var id: String { key }

    public init(_ key: String, _ de: String, _ en: String, hint: L? = nil, short: Bool = false) {
        self.key = key
        self.prompt = L(de, en)
        self.hint = hint
        self.isShort = short
    }
}

public enum QuestionCatalog {

    /// Onboarding 5.1 – identity.
    public static let identity: [Question] = [
        Question("today", "Wer bin ich heute?", "Who am I today?"),
        Question("become", "Wer möchte ich werden?", "Who do I want to become?"),
        Question("admire", "Welche Eigenschaften bewundere ich an anderen Menschen?", "Which qualities do I admire in other people?"),
        Question("strengthen", "Welche meiner Eigenschaften möchte ich stärken?", "Which of my qualities do I want to strengthen?"),
        Question("weaknesses", "Welche meiner Schwächen hindern mich aktuell daran, mein Potenzial auszuschöpfen?", "Which of my weaknesses currently keep me from realising my potential?"),
        Question("knownFor", "Wofür möchte ich bekannt sein?", "What do I want to be known for?"),
        Question("perceived", "Wie möchte ich von anderen Menschen wahrgenommen werden?", "How do I want to be perceived by others?"),
        Question("principles", "Welche Prinzipien möchte ich niemals verletzen?", "Which principles do I never want to violate?"),
        Question("success", "Was bedeutet Erfolg für mich persönlich?", "What does success mean to me personally?"),
        Question("freedom", "Was bedeutet Freiheit für mich?", "What does freedom mean to me?"),
        Question("legacy", "Was möchte ich in meinem Leben hinterlassen?", "What do I want to leave behind in my life?"),
        Question("regret", "Was würde ich später bereuen, nicht versucht zu haben?", "What would I later regret not having tried?"),
        Question("invest", "Was bin ich bereit, für meine Ziele zu investieren?", "What am I willing to invest in my goals?"),
        Question("notSacrifice", "Welche Opfer bin ich ausdrücklich nicht bereit zu bringen?", "Which sacrifices am I explicitly not willing to make?")
    ]

    /// Morning ritual (section 9). Energy, mood, mission and priorities are separate fields.
    public static let morning: [Question] = [
        Question("feeling", "Wie fühle ich mich heute?", "How do I feel today?"),
        Question("keyAction", "Welche Handlung bringt mich meinem langfristigen Ziel am nächsten?", "Which action brings me closest to my long-term goal?"),
        Question("challenge", "Welche Herausforderung werde ich heute bewusst annehmen?", "Which challenge will I consciously accept today?"),
        Question("traitNote", "Welche Charaktereigenschaft möchte ich heute trainieren – und wie?", "Which character trait do I want to train today – and how?"),
        Question("distractions", "Was könnte mich heute ablenken?", "What could distract me today?"),
        Question("response", "Wie möchte ich auf mögliche Schwierigkeiten reagieren?", "How do I want to respond to possible difficulties?"),
        Question("control", "Was liegt heute in meiner Kontrolle?", "What is within my control today?"),
        Question("gratitude", "Wofür bin ich dankbar?", "What am I grateful for?")
    ]

    /// Evening ritual (section 10). Goals achieved / promises kept are separate fields.
    public static let evening: [Question] = [
        Question("learned", "Was habe ich heute gelernt?", "What did I learn today?", short: true),
        Question("closer", "Welche Handlung hat mich meinem zukünftigen Ich nähergebracht?", "Which action brought me closer to my future self?"),
        Question("timeLost", "Wo habe ich heute unnötig Zeit verloren?", "Where did I lose time unnecessarily today?"),
        Question("handledWell", "Welche schwierige Situation habe ich erfolgreich bewältigt?", "Which difficult situation did I handle well?"),
        Question("emotional", "Wo habe ich unüberlegt oder emotional reagiert?", "Where did I react rashly or emotionally?"),
        Question("better", "Was hätte ich besser machen können?", "What could I have done better?"),
        Question("keyDecision", "Welche Entscheidung war heute besonders wichtig?", "Which decision was particularly important today?"),
        Question("tomorrow", "Was werde ich morgen anders machen?", "What will I do differently tomorrow?", short: true),
        Question("proud", "Worauf bin ich heute stolz?", "What am I proud of today?", short: true),
        Question("gratitude", "Wofür bin ich dankbar?", "What am I grateful for?")
    ]

    /// Future self per horizon (section 6.2).
    public static let futureSelf: [Question] = [
        Question("live", "Wo lebe ich?", "Where do I live?"),
        Question("work", "Wie sieht mein berufliches Leben aus?", "What does my professional life look like?"),
        Question("position", "Welche Position und Verantwortung habe ich?", "What position and responsibility do I have?"),
        Question("finances", "Wie sieht meine finanzielle Situation aus?", "What does my financial situation look like?"),
        Question("skills", "Welche Fähigkeiten habe ich erworben?", "Which skills have I acquired?"),
        Question("languages", "Welche Sprachen spreche ich?", "Which languages do I speak?"),
        Question("studied", "Welche Bücher und Wissensgebiete habe ich studiert?", "Which books and fields have I studied?"),
        Question("body", "Wie ist mein körperlicher Zustand?", "What is my physical condition?"),
        Question("people", "Welche Menschen umgeben mich?", "Which people surround me?"),
        Question("typicalDay", "Wie sieht mein typischer Tagesablauf aus?", "What does my typical day look like?"),
        Question("traits", "Welche Charaktereigenschaften habe ich entwickelt?", "Which character traits have I developed?"),
        Question("achieved", "Was habe ich erreicht?", "What have I achieved?"),
        Question("contribution", "Welchen Beitrag leiste ich für andere?", "What do I contribute to others?"),
        Question("satisfaction", "Was macht mich zufrieden?", "What makes me content?")
    ]

    /// Reflection after finishing a book (section 13.6).
    public static let bookReflection: [Question] = [
        Question("insights", "Was sind die fünf wichtigsten Erkenntnisse?", "What are the five most important insights?"),
        Question("beliefs", "Welche Ideen haben meine bisherigen Überzeugungen verändert?", "Which ideas changed my previous beliefs?"),
        Question("disagree", "Welchen Argumenten widerspreche ich?", "Which arguments do I disagree with?"),
        Question("professional", "Was kann ich auf mein berufliches Leben übertragen?", "What can I apply to my professional life?"),
        Question("personal", "Was kann ich auf mein persönliches Leben übertragen?", "What can I apply to my personal life?"),
        Question("action", "Welche konkrete Handlung werde ich daraus ableiten?", "Which concrete action will I derive from it?"),
        Question("trait", "Welche Charaktereigenschaft kann ich damit verbessern?", "Which character trait can I improve with it?")
    ]

    public static let weeklyReview: [Question] = [
        Question("achieved", "Was habe ich diese Woche erreicht?", "What did I achieve this week?", short: true),
        Question("goals", "Welche Ziele habe ich vorangebracht?", "Which goals did I advance?"),
        Question("commitments", "Welche Verpflichtungen habe ich eingehalten?", "Which commitments did I keep?"),
        Question("habitsGood", "Welche Gewohnheiten funktionieren gut?", "Which habits work well?"),
        Question("habitsBad", "Welche Gewohnheiten funktionieren nicht?", "Which habits do not work?"),
        Question("reading", "Wie viel habe ich gelesen?", "How much did I read?"),
        Question("learned", "Was habe ich gelernt?", "What did I learn?"),
        Question("decisions", "Welche schwierigen Entscheidungen habe ich getroffen?", "Which difficult decisions did I make?"),
        Question("timeLost", "Was hat mich unnötig Zeit gekostet?", "What cost me time unnecessarily?"),
        Question("success", "Was war mein größter Erfolg?", "What was my biggest success?", short: true),
        Question("insight", "Was war meine wichtigste Erkenntnis?", "What was my most important insight?", short: true)
    ]

    public static let monthlyReview: [Question] = [
        Question("monthGoals", "Wie ist der Fortschritt meiner Monatsziele?", "How are my monthly goals progressing?"),
        Question("yearGoals", "Wie ist der Fortschritt meiner Jahresziele?", "How are my annual goals progressing?"),
        Question("reading", "Wie war mein Lesefortschritt?", "How was my reading progress?"),
        Question("habits", "Wie haben sich meine Gewohnheiten entwickelt?", "How did my habits develop?"),
        Question("physical", "Wie war meine körperliche Entwicklung?", "How was my physical development?"),
        Question("career", "Wie war meine berufliche Entwicklung?", "How was my professional development?"),
        Question("successes", "Welche persönlichen Erfolge gab es?", "Which personal successes were there?"),
        Question("deviations", "Wo bin ich von meiner Lebensstrategie abgewichen?", "Where did I deviate from my life strategy?"),
        Question("adjustments", "Wo besteht Anpassungsbedarf?", "Where do I need to adjust?")
    ]

    public static let quarterlyReview: [Question] = [
        Question("currentState", "Current State – wo stehe ich heute?", "Current state – where do I stand today?"),
        Question("targetState", "Target State – wo will ich stehen?", "Target state – where do I want to stand?"),
        Question("gap", "Gap Analysis – was trennt beide Zustände?", "Gap analysis – what separates the two?"),
        Question("priorities", "Strategic Priorities – was ist jetzt entscheidend?", "Strategic priorities – what matters now?"),
        Question("portfolio", "Goal Portfolio – ist mein Zielportfolio ausgewogen?", "Goal portfolio – is my portfolio balanced?"),
        Question("risks", "Welche Risiken sehe ich?", "Which risks do I see?"),
        Question("resources", "Welche Ressourcen stehen mir zur Verfügung?", "Which resources are available to me?"),
        Question("capacity", "Wie ist meine persönliche Kapazität?", "What is my personal capacity?"),
        Question("opportunities", "Welche strategischen Chancen erkenne ich?", "Which strategic opportunities do I see?"),
        Question("continue", "Welche Ziele setze ich fort?", "Which goals do I continue?"),
        Question("adjust", "Welche Ziele passe ich an?", "Which goals do I adjust?"),
        Question("stop", "Welche Ziele stelle ich bewusst ein?", "Which goals do I consciously stop?")
    ]

    public static let annualReview: [Question] = [
        Question("successes", "Was waren meine wichtigsten Erfolge?", "What were my most important achievements?"),
        Question("setbacks", "Was waren meine wichtigsten Rückschläge – und was habe ich daraus gelernt?", "What were my most important setbacks – and what did I learn?"),
        Question("character", "Wie hat sich mein Charakter entwickelt?", "How has my character developed?"),
        Question("career", "Wie hat sich meine berufliche Situation entwickelt?", "How has my professional situation developed?"),
        Question("values", "Haben sich meine Werte verändert?", "Have my values changed?"),
        Question("visionChanges", "Wie hat sich meine langfristige Lebensvision verändert?", "How has my long-term life vision changed?"),
        Question("memories", "Was sind meine wichtigsten Erinnerungen?", "What are my most important memories?"),
        Question("lessons", "Welche Lehre nehme ich mit in das nächste Jahr?", "Which lesson do I take into next year?"),
        Question("nextYear", "Wofür soll das kommende Jahr stehen?", "What should next year stand for?")
    ]

    public static func review(_ kind: ReviewKind) -> [Question] {
        switch kind {
        case .weekly: return weeklyReview
        case .monthly: return monthlyReview
        case .quarterly: return quarterlyReview
        case .annual: return annualReview
        }
    }

    /// Strategic decision journal (section 15). Model fields are optional.
    public static let decision: [Question] = [
        Question("situation", "Ausgangssituation", "Initial situation"),
        Question("problem", "Problemstellung", "Problem statement"),
        Question("desiredOutcome", "Gewünschtes Ergebnis", "Desired outcome"),
        Question("stakeholders", "Relevante Stakeholder", "Relevant stakeholders"),
        Question("interests", "Interessen der Beteiligten", "Interests of those involved"),
        Question("opportunities", "Chancen", "Opportunities"),
        Question("risks", "Risiken", "Risks"),
        Question("unintended", "Mögliche unbeabsichtigte Folgen", "Possible unintended consequences"),
        Question("shortTerm", "Kurzfristige Auswirkungen", "Short-term effects"),
        Question("longTerm", "Langfristige Auswirkungen", "Long-term effects"),
        Question("assumptions", "Eigene Annahmen", "My assumptions"),
        Question("facts", "Verfügbare Fakten", "Available facts"),
        Question("uncertainties", "Bestehende Unsicherheiten", "Existing uncertainties"),
        Question("emotionalState", "Eigene emotionale Verfassung", "My emotional state"),
        Question("rationale", "Begründung der gewählten Option", "Rationale for the chosen option"),
        Question("expectedOutcome", "Erwartetes Ergebnis", "Expected outcome")
    ]

    public static let decisionModels: [Question] = [
        Question("firstPrinciples", "First-Principles-Thinking", "First-principles thinking",
                 hint: L("Welche grundlegenden Wahrheiten gelten unabhängig von Konventionen? Was folgt daraus?", "Which fundamental truths hold regardless of convention? What follows?")),
        Question("secondOrder", "Second-Order-Thinking", "Second-order thinking",
                 hint: L("Und dann? Welche Folgen haben die Folgen – in 10 Minuten, 10 Monaten, 10 Jahren?", "And then? What are the consequences of the consequences – in 10 minutes, 10 months, 10 years?")),
        Question("preMortem", "Pre-Mortem-Analyse", "Pre-mortem analysis",
                 hint: L("Angenommen, die Entscheidung ist in einem Jahr gescheitert: Warum?", "Assume the decision failed a year from now: why?")),
        Question("scenarios", "Szenarioanalyse", "Scenario analysis",
                 hint: L("Best Case, Base Case, Worst Case – und wie wahrscheinlich ist jedes?", "Best, base and worst case – and how likely is each?")),
        Question("opportunityCost", "Opportunity-Cost-Analyse", "Opportunity cost analysis",
                 hint: L("Worauf verzichte ich, wenn ich diese Option wähle?", "What do I give up by choosing this option?"))
    ]

    /// Career profile (section 16).
    public static let career: [Question] = [
        Question("currentPosition", "Aktuelle Position", "Current position"),
        Question("targetPositions", "Angestrebte Positionen", "Target positions"),
        Question("developmentGoals", "Berufliche Entwicklungsziele", "Professional development goals"),
        Question("leadershipExperience", "Führungserfahrung", "Leadership experience"),
        Question("strategicResponsibility", "Strategische Verantwortung", "Strategic responsibility"),
        Question("executivePresence", "Executive Presence – wie wirke ich?", "Executive presence – how do I come across?"),
        Question("network", "Berufliches Netzwerk", "Professional network")
    ]

    /// Final reflection of the 90-day programme.
    public static let programmeFinal: [Question] = [
        Question("changed", "Was hat sich in den 90 Tagen an mir verändert?", "What changed in me over the 90 days?"),
        Question("stable", "Welche Gewohnheiten sind stabil geworden?", "Which habits have become stable?"),
        Question("hardest", "Was war am schwersten – und warum?", "What was hardest – and why?"),
        Question("proud", "Worauf bin ich stolz?", "What am I proud of?"),
        Question("identity", "Wie beschreibe ich mich heute im Vergleich zu Tag 1?", "How do I describe myself today compared to day 1?"),
        Question("next", "Wie führe ich mein persönliches Entwicklungssystem eigenständig weiter?", "How will I continue my personal development system on my own?")
    ]
}
