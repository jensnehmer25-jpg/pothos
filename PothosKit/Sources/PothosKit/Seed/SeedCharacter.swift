import Foundation

public extension SeedCatalog {

    struct TraitSeed: Sendable {
        public let key: String
        public let name: L
        public let pillar: Pillar
        public let definition: L
        public let practices: L
        public let indicators: L
    }

    static let traits: [TraitSeed] = [
        TraitSeed(key: "vision", name: L("Vision", "Vision"), pillar: .alexander,
                  definition: L("Ein klares, anziehendes Bild der eigenen Zukunft entwickeln und daran festhalten.", "Developing a clear, compelling picture of one's future and holding on to it."),
                  practices: L("Future-Self-Beschreibung pflegen; Wochenziele mit der Lebensvision abgleichen.", "Maintain the future-self description; align weekly goals with the life vision."),
                  indicators: L("Ich kann in zwei Sätzen sagen, wohin ich will; meine Woche spiegelt das wider.", "I can state in two sentences where I am going; my week reflects it.")),
        TraitSeed(key: "ambition", name: L("Ehrgeiz", "Ambition"), pillar: .alexander,
                  definition: L("Das Streben nach Außergewöhnlichem – verbunden mit Verantwortung.", "Striving for the exceptional – combined with responsibility."),
                  practices: L("Ein Ziel bewusst größer formulieren; Fortschritt wöchentlich prüfen.", "Deliberately formulate one goal bigger; check progress weekly."),
                  indicators: L("Ich setze mir Ziele, die mich fordern, und verfolge sie über Monate.", "I set goals that challenge me and pursue them for months.")),
        TraitSeed(key: "courage", name: L("Mut", "Courage"), pillar: .alexander,
                  definition: L("Trotz Unsicherheit und Angst das Richtige tun.", "Doing the right thing despite uncertainty and fear."),
                  practices: L("Jede Woche ein vermiedenes Gespräch führen.", "Have one avoided conversation each week."),
                  indicators: L("Ich spreche Probleme früh und sachlich an.", "I address problems early and objectively.")),
        TraitSeed(key: "determination", name: L("Entschlossenheit", "Determination"), pillar: .alexander,
                  definition: L("Entscheidungen treffen und konsequent umsetzen.", "Making decisions and implementing them consistently."),
                  practices: L("Offene Entscheidungen mit Frist versehen; Entscheidungsjournal nutzen.", "Give open decisions a deadline; use the decision journal."),
                  indicators: L("Ich schiebe Entscheidungen nicht ohne Grund auf.", "I do not postpone decisions without reason.")),
        TraitSeed(key: "willpower", name: L("Willenskraft", "Willpower"), pillar: .aurelius,
                  definition: L("Kurzfristigen Impulsen zugunsten langfristiger Ziele widerstehen.", "Resisting short-term impulses in favour of long-term goals."),
                  practices: L("Versuchungen durch Umgebungsgestaltung reduzieren, statt nur auf Willenskraft zu setzen.", "Reduce temptations by shaping the environment instead of relying on willpower alone."),
                  indicators: L("Ich halte Vorsätze auch an anstrengenden Tagen.", "I keep resolutions even on tiring days.")),
        TraitSeed(key: "discipline", name: L("Disziplin", "Discipline"), pillar: .aurelius,
                  definition: L("Handeln unabhängig von kurzfristiger Motivation.", "Acting regardless of short-term motivation."),
                  practices: L("Das Wichtigste zuerst; feste Zeitblöcke.", "Most important thing first; fixed time blocks."),
                  indicators: L("Meine Routinen laufen auch ohne Motivation.", "My routines run even without motivation.")),
        TraitSeed(key: "selfControl", name: L("Selbstbeherrschung", "Self-control"), pillar: .machiavelli,
                  definition: L("Die eigenen Reaktionen bewusst steuern, statt von Emotionen gesteuert zu werden.", "Consciously steering one's reactions instead of being steered by emotions."),
                  practices: L("Vor Reaktionen kurz innehalten; Fakten von Interpretationen trennen.", "Pause before reacting; separate facts from interpretations."),
                  indicators: L("Ich reagiere unter Druck ruhig und überlegt.", "I respond calmly and deliberately under pressure.")),
        TraitSeed(key: "strategicThinking", name: L("Strategisches Denken", "Strategic thinking"), pillar: .machiavelli,
                  definition: L("Zusammenhänge, Interessen und Folgen über mehrere Schritte durchdenken.", "Thinking through connections, interests and consequences over several steps."),
                  practices: L("Second-Order-Thinking bei wichtigen Entscheidungen; Optionen statt Ja/Nein.", "Second-order thinking for important decisions; options instead of yes/no."),
                  indicators: L("Ich erkenne Konsequenzen, bevor sie eintreten.", "I recognise consequences before they happen.")),
        TraitSeed(key: "diplomacy", name: L("Diplomatie", "Diplomacy"), pillar: .machiavelli,
                  definition: L("Interessen ausgleichen, ohne die eigene Position aufzugeben.", "Balancing interests without giving up one's own position."),
                  practices: L("Vor Gesprächen die Interessen aller Beteiligten notieren.", "Note everyone's interests before conversations."),
                  indicators: L("Konflikte enden öfter mit tragfähigen Vereinbarungen.", "Conflicts more often end in workable agreements.")),
        TraitSeed(key: "peopleSkills", name: L("Menschenkenntnis", "Understanding people"), pillar: .machiavelli,
                  definition: L("Motive, Bedürfnisse und Muster anderer Menschen verstehen.", "Understanding the motives, needs and patterns of other people."),
                  practices: L("Nach Gesprächen Beobachtungen festhalten.", "Record observations after conversations."),
                  indicators: L("Ich kann Reaktionen anderer realistisch einschätzen.", "I can realistically anticipate others' reactions.")),
        TraitSeed(key: "curiosity", name: L("Intellektuelle Neugier", "Intellectual curiosity"), pillar: .aristotle,
                  definition: L("Freude am Verstehen – auch jenseits des eigenen Fachgebiets.", "Joy in understanding – also beyond one's own field."),
                  practices: L("Regelmäßig ein Thema außerhalb der Spezialisierung studieren.", "Regularly study a topic outside one's specialisation."),
                  indicators: L("Ich lese und frage breit und tief.", "I read and ask broadly and deeply.")),
        TraitSeed(key: "judgement", name: L("Urteilsvermögen", "Judgement"), pillar: .aristotle,
                  definition: L("Situationen nüchtern bewerten und angemessen entscheiden.", "Assessing situations soberly and deciding appropriately."),
                  practices: L("Entscheidungen später mit dem Ergebnis abgleichen.", "Compare decisions with outcomes later."),
                  indicators: L("Meine Einschätzungen erweisen sich häufig als treffend.", "My assessments often prove accurate.")),
        TraitSeed(key: "integrity", name: L("Integrität", "Integrity"), pillar: .aristotle,
                  definition: L("Übereinstimmung von Werten, Worten und Taten.", "Consistency of values, words and actions."),
                  practices: L("Zusagen dokumentieren und einhalten; Fehler eingestehen.", "Document and keep commitments; admit mistakes."),
                  indicators: L("Andere verlassen sich auf mein Wort.", "Others rely on my word.")),
        TraitSeed(key: "loyalty", name: L("Loyalität", "Loyalty"), pillar: .aristotle,
                  definition: L("Verlässlich zu Menschen und Prinzipien stehen – ohne blinden Gehorsam.", "Standing reliably by people and principles – without blind obedience."),
                  practices: L("Wichtige Beziehungen bewusst pflegen.", "Consciously nurture important relationships."),
                  indicators: L("Ich stehe zu anderen, auch wenn es unbequem ist.", "I stand by others even when it is uncomfortable.")),
        TraitSeed(key: "resilience", name: L("Resilienz", "Resilience"), pillar: .aurelius,
                  definition: L("Nach Rückschlägen handlungsfähig bleiben und lernen.", "Remaining capable of action after setbacks and learning from them."),
                  practices: L("Rückschläge im Journal als Informationsquelle auswerten.", "Analyse setbacks in the journal as a source of information."),
                  indicators: L("Ich finde nach Rückschlägen schnell zu meinem Plan zurück.", "I quickly return to my plan after setbacks.")),
        TraitSeed(key: "focus", name: L("Konzentrationsfähigkeit", "Focus"), pillar: .aurelius,
                  definition: L("Aufmerksamkeit über längere Zeit auf eine Aufgabe richten.", "Directing attention to one task over a long period."),
                  practices: L("Deep-Work-Blöcke ohne Telefon.", "Deep-work blocks without phone."),
                  indicators: L("Ich arbeite 60–90 Minuten am Stück konzentriert.", "I work with focus for 60–90 minutes at a time.")),
        TraitSeed(key: "patience", name: L("Geduld", "Patience"), pillar: .aurelius,
                  definition: L("Langfristige Entwicklungen aushalten, ohne den Kurs zu verlieren.", "Enduring long-term developments without losing course."),
                  practices: L("Fortschritt über Quartale statt Tage betrachten.", "View progress over quarters rather than days."),
                  indicators: L("Ich bleibe bei Zielen, auch wenn Ergebnisse auf sich warten lassen.", "I stay with goals even when results take time.")),
        TraitSeed(key: "responsibility", name: L("Verantwortungsbewusstsein", "Sense of responsibility"), pillar: .aurelius,
                  definition: L("Für eigene Entscheidungen und deren Folgen einstehen.", "Standing up for one's decisions and their consequences."),
                  practices: L("Ungeklärte Situationen aktiv übernehmen.", "Actively take over unresolved situations."),
                  indicators: L("Ich suche Lösungen statt Schuldige.", "I look for solutions rather than culprits.")),
        TraitSeed(key: "communication", name: L("Kommunikationsfähigkeit", "Communication"), pillar: .machiavelli,
                  definition: L("Klar, adressatengerecht und überzeugend kommunizieren.", "Communicating clearly, appropriately and convincingly."),
                  practices: L("Kernbotschaft vor jedem wichtigen Termin in einem Satz formulieren.", "Formulate the key message in one sentence before every important meeting."),
                  indicators: L("Meine Botschaften werden verstanden und behalten.", "My messages are understood and remembered.")),
        TraitSeed(key: "leadership", name: L("Führungsfähigkeit", "Leadership"), pillar: .alexander,
                  definition: L("Menschen Orientierung geben, befähigen und Verantwortung übernehmen.", "Giving people direction, enabling them and taking responsibility."),
                  practices: L("Regelmäßig Feedback einholen; Verantwortung für Ergebnisse übernehmen.", "Regularly ask for feedback; take responsibility for results."),
                  indicators: L("Andere folgen meiner Richtung freiwillig.", "Others follow my direction voluntarily."))
    ]

    struct ChallengeSeed: Sendable {
        public let key: String
        public let category: ChallengeCategory
        public let title: L
        public let traitKeys: [String]
    }

    static let challenges: [ChallengeSeed] = [
        ChallengeSeed(key: "c1", category: .courage, title: L("Führe ein schwieriges, aber notwendiges Gespräch.", "Have a difficult but necessary conversation."), traitKeys: ["courage"]),
        ChallengeSeed(key: "c2", category: .courage, title: L("Vertrete eine begründete Position, auch wenn andere widersprechen.", "Defend a well-founded position even when others disagree."), traitKeys: ["courage", "communication"]),
        ChallengeSeed(key: "c3", category: .courage, title: L("Übernimm Verantwortung für eine ungeklärte Situation.", "Take responsibility for an unresolved situation."), traitKeys: ["courage", "responsibility", "leadership"]),
        ChallengeSeed(key: "c4", category: .courage, title: L("Bitte um ehrliches Feedback zu einer deiner Arbeiten.", "Ask for honest feedback on one of your pieces of work."), traitKeys: ["courage", "judgement"]),
        ChallengeSeed(key: "c5", category: .courage, title: L("Melde dich freiwillig für eine Aufgabe außerhalb deiner Komfortzone.", "Volunteer for a task outside your comfort zone."), traitKeys: ["courage", "ambition"]),
        ChallengeSeed(key: "d1", category: .discipline, title: L("Bearbeite zuerst die wichtigste Aufgabe des Tages.", "Work on the most important task of the day first."), traitKeys: ["discipline", "focus"]),
        ChallengeSeed(key: "d2", category: .discipline, title: L("Arbeite 60 Minuten ohne digitale Ablenkung.", "Work 60 minutes without digital distraction."), traitKeys: ["discipline", "focus"]),
        ChallengeSeed(key: "d3", category: .discipline, title: L("Halte eine selbst gesetzte Verpflichtung ein.", "Keep a commitment you set yourself."), traitKeys: ["discipline", "integrity"]),
        ChallengeSeed(key: "d4", category: .discipline, title: L("Beende eine angefangene Aufgabe, bevor du eine neue beginnst.", "Finish a started task before beginning a new one."), traitKeys: ["discipline", "willpower"]),
        ChallengeSeed(key: "d5", category: .discipline, title: L("Verzichte heute bewusst auf eine bequeme Ablenkung.", "Consciously forgo a comfortable distraction today."), traitKeys: ["willpower"]),
        ChallengeSeed(key: "s1", category: .strategy, title: L("Analysiere die Interessen verschiedener Stakeholder.", "Analyse the interests of different stakeholders."), traitKeys: ["strategicThinking", "peopleSkills"]),
        ChallengeSeed(key: "s2", category: .strategy, title: L("Entwickle drei Optionen für eine komplexe Entscheidung.", "Develop three options for a complex decision."), traitKeys: ["strategicThinking", "judgement"]),
        ChallengeSeed(key: "s3", category: .strategy, title: L("Bewerte die langfristigen Konsequenzen einer kurzfristig attraktiven Handlung.", "Assess the long-term consequences of a short-term attractive action."), traitKeys: ["strategicThinking", "patience"]),
        ChallengeSeed(key: "s4", category: .strategy, title: L("Formuliere für ein aktuelles Vorhaben Diagnose, Leitlinie und kohärente Maßnahmen.", "Formulate diagnosis, guiding policy and coherent actions for a current initiative."), traitKeys: ["strategicThinking", "vision"]),
        ChallengeSeed(key: "s5", category: .strategy, title: L("Bereite ein wichtiges Gespräch mit Ziel, Grenze und Alternativen vor.", "Prepare an important conversation with goal, limit and alternatives."), traitKeys: ["diplomacy", "strategicThinking"]),
        ChallengeSeed(key: "i1", category: .intellect, title: L("Studiere ein Thema außerhalb deiner beruflichen Spezialisierung.", "Study a topic outside your professional specialisation."), traitKeys: ["curiosity"]),
        ChallengeSeed(key: "i2", category: .intellect, title: L("Fasse eine komplexe Idee in eigenen Worten zusammen.", "Summarise a complex idea in your own words."), traitKeys: ["curiosity", "communication"]),
        ChallengeSeed(key: "i3", category: .intellect, title: L("Beschäftige dich bewusst mit einer Gegenposition zu deiner Überzeugung.", "Deliberately engage with a position opposed to your belief."), traitKeys: ["judgement", "curiosity"]),
        ChallengeSeed(key: "i4", category: .intellect, title: L("Erkläre jemandem ein Konzept, das du kürzlich gelernt hast.", "Explain a concept you recently learned to someone."), traitKeys: ["communication", "curiosity"]),
        ChallengeSeed(key: "m1", category: .selfControl, title: L("Reagiere in einer schwierigen Situation bewusst statt impulsiv.", "Respond deliberately rather than impulsively in a difficult situation."), traitKeys: ["selfControl"]),
        ChallengeSeed(key: "m2", category: .selfControl, title: L("Unterscheide zwischen Tatsachen und deinen Interpretationen.", "Distinguish between facts and your interpretations."), traitKeys: ["selfControl", "judgement"]),
        ChallengeSeed(key: "m3", category: .selfControl, title: L("Prüfe, ob eine emotionale Reaktion deiner langfristigen Strategie dient.", "Check whether an emotional reaction serves your long-term strategy."), traitKeys: ["selfControl", "strategicThinking"]),
        ChallengeSeed(key: "m4", category: .selfControl, title: L("Warte 24 Stunden, bevor du auf eine provozierende Nachricht antwortest.", "Wait 24 hours before replying to a provocative message."), traitKeys: ["selfControl", "patience"]),
        ChallengeSeed(key: "n1", category: .integrity, title: L("Gestehe einen Fehler ein.", "Admit a mistake."), traitKeys: ["integrity", "courage"]),
        ChallengeSeed(key: "n2", category: .integrity, title: L("Halte eine Verpflichtung ein, obwohl es unbequem ist.", "Keep a commitment even though it is inconvenient."), traitKeys: ["integrity", "loyalty"]),
        ChallengeSeed(key: "n3", category: .integrity, title: L("Triff eine Entscheidung im Einklang mit deinen Werten.", "Make a decision in line with your values."), traitKeys: ["integrity"]),
        ChallengeSeed(key: "n4", category: .integrity, title: L("Gib jemandem Anerkennung, der sie verdient hat – öffentlich.", "Give credit publicly to someone who deserves it."), traitKeys: ["integrity", "leadership"])
    ]

    // MARK: Books

    struct BookSeed: Sendable {
        public let key: String
        public let title: L
        public let author: String
        public let pillar: Pillar
        public let category: L
        public let criticalNote: L
    }

    /// Curated starter library (section 13.5). No ISBNs, editions, years or
    /// page counts are invented – fill them in from your own edition or via
    /// the optional book search.
    static let books: [BookSeed] = {
        let power = L("Kritische Einordnung: Das Buch beschreibt Macht- und Einflussmechanismen. Es ist eine Analyse, keine moralische Handlungsempfehlung. Lies es, um Muster zu erkennen und dich davor zu schützen – nicht, um andere zu manipulieren.",
                      "Critical note: The book describes mechanisms of power and influence. It is an analysis, not a moral recommendation. Read it to recognise patterns and protect yourself – not to manipulate others.")
        let history = L("Kritische Einordnung: Antike Quellen idealisieren Eroberung und Heldentum. Lies sie als Studie über Vision, Führung und deren Kosten – einschließlich Gewalt und Hybris.",
                        "Critical note: Ancient sources idealise conquest and heroism. Read them as a study of vision, leadership and their costs – including violence and hubris.")
        let none = L("", "")
        return [
            BookSeed(key: "arrian", title: L("Der Alexanderzug", "The Campaigns of Alexander"), author: "Arrian", pillar: .alexander, category: L("Geschichte", "History"), criticalNote: history),
            BookSeed(key: "plutarch", title: L("Alexander und Caesar", "Alexander and Caesar"), author: "Plutarch", pillar: .alexander, category: L("Geschichte / Biografie", "History / biography"), criticalNote: history),
            BookSeed(key: "iliad", title: L("Ilias", "Iliad"), author: "Homer", pillar: .alexander, category: L("Epos", "Epic"), criticalNote: history),
            BookSeed(key: "lanefox", title: L("Alexander der Große", "Alexander the Great"), author: "Robin Lane Fox", pillar: .alexander, category: L("Geschichte / Biografie", "History / biography"), criticalNote: none),
            BookSeed(key: "ethics", title: L("Nikomachische Ethik", "Nicomachean Ethics"), author: "Aristoteles", pillar: .aristotle, category: L("Philosophie", "Philosophy"), criticalNote: none),
            BookSeed(key: "politics", title: L("Politik", "Politics"), author: "Aristoteles", pillar: .aristotle, category: L("Philosophie", "Philosophy"),
                     criticalNote: L("Kritische Einordnung: Enthält aus heutiger Sicht inakzeptable Positionen (z. B. zur Sklaverei). Lies es historisch-kritisch.", "Critical note: Contains positions that are unacceptable today (e.g. on slavery). Read it historically and critically.")),
            BookSeed(key: "republic", title: L("Der Staat", "The Republic"), author: "Platon", pillar: .aristotle, category: L("Philosophie", "Philosophy"), criticalNote: none),
            BookSeed(key: "kahneman", title: L("Schnelles Denken, langsames Denken", "Thinking, Fast and Slow"), author: "Daniel Kahneman", pillar: .aristotle, category: L("Psychologie", "Psychology"), criticalNote: none),
            BookSeed(key: "frankl", title: L("… trotzdem Ja zum Leben sagen", "Man's Search for Meaning"), author: "Viktor Frankl", pillar: .aristotle, category: L("Philosophie / Psychologie", "Philosophy / psychology"), criticalNote: none),
            BookSeed(key: "meditations", title: L("Selbstbetrachtungen", "Meditations"), author: "Marc Aurel", pillar: .aurelius, category: L("Philosophie / Stoa", "Philosophy / Stoicism"), criticalNote: none),
            BookSeed(key: "enchiridion", title: L("Handbüchlein der Moral", "Enchiridion"), author: "Epiktet", pillar: .aurelius, category: L("Philosophie / Stoa", "Philosophy / Stoicism"), criticalNote: none),
            BookSeed(key: "lucilius", title: L("Briefe an Lucilius", "Letters to Lucilius"), author: "Seneca", pillar: .aurelius, category: L("Philosophie / Stoa", "Philosophy / Stoicism"), criticalNote: none),
            BookSeed(key: "brevity", title: L("Von der Kürze des Lebens", "On the Shortness of Life"), author: "Seneca", pillar: .aurelius, category: L("Philosophie / Stoa", "Philosophy / Stoicism"), criticalNote: none),
            BookSeed(key: "clear", title: L("Die 1%-Methode", "Atomic Habits"), author: "James Clear", pillar: .aurelius, category: L("Gewohnheiten", "Habits"), criticalNote: none),
            BookSeed(key: "newport", title: L("Konzentriert arbeiten", "Deep Work"), author: "Cal Newport", pillar: .aurelius, category: L("Produktivität", "Productivity"), criticalNote: none),
            BookSeed(key: "prince", title: L("Der Fürst", "The Prince"), author: "Niccolò Machiavelli", pillar: .machiavelli, category: L("Politische Philosophie", "Political philosophy"),
                     criticalNote: L("Kritische Einordnung: Ein nüchterner Blick auf Macht im Florenz der Renaissance. Wertvoll für Realismus und Menschenkenntnis – keine Anleitung zu Rücksichtslosigkeit. Lies ergänzend die Discorsi, die Machiavellis republikanische Überzeugungen zeigen.",
                                     "Critical note: A sober view of power in Renaissance Florence. Valuable for realism and understanding people – not a guide to ruthlessness. Read the Discourses as well, which show Machiavelli's republican convictions.")),
            BookSeed(key: "discorsi", title: L("Discorsi", "Discourses on Livy"), author: "Niccolò Machiavelli", pillar: .machiavelli, category: L("Politische Philosophie", "Political philosophy"), criticalNote: none),
            BookSeed(key: "suntzu", title: L("Die Kunst des Krieges", "The Art of War"), author: "Sunzi", pillar: .machiavelli, category: L("Strategie", "Strategy"),
                     criticalNote: L("Kritische Einordnung: Militärische Strategie lässt sich nur begrenzt auf Beruf und Privatleben übertragen. Kooperation ist meist kein Krieg.", "Critical note: Military strategy transfers only partially to work and private life. Cooperation is usually not war.")),
            BookSeed(key: "48laws", title: L("Die 48 Gesetze der Macht", "The 48 Laws of Power"), author: "Robert Greene", pillar: .machiavelli, category: L("Macht / Strategie", "Power / strategy"), criticalNote: power),
            BookSeed(key: "humanNature", title: L("Die Gesetze der menschlichen Natur", "The Laws of Human Nature"), author: "Robert Greene", pillar: .machiavelli, category: L("Psychologie / Strategie", "Psychology / strategy"), criticalNote: power),
            BookSeed(key: "gracian", title: L("Handorakel und Kunst der Weltklugheit", "The Art of Worldly Wisdom"), author: "Baltasar Gracián", pillar: .machiavelli, category: L("Lebensklugheit", "Worldly wisdom"),
                     criticalNote: L("Kritische Einordnung: Klugheitsregeln des 17. Jahrhunderts – teils taktisch und auf Selbstschutz bedacht. Prüfe jede Maxime an deinen Werten.", "Critical note: 17th-century rules of prudence – partly tactical and self-protective. Test each maxim against your values.")),
            BookSeed(key: "voss", title: L("Kompromisslos verhandeln", "Never Split the Difference"), author: "Chris Voss", pillar: .machiavelli, category: L("Verhandlung", "Negotiation"),
                     criticalNote: L("Kritische Einordnung: Techniken aus Geiselverhandlungen. Wirksam – und deshalb verantwortungsvoll einzusetzen. Ziel ist Verständnis, nicht Übervorteilung.", "Critical note: Techniques from hostage negotiation. Effective – and therefore to be used responsibly. The aim is understanding, not taking advantage.")),
            BookSeed(key: "rumelt", title: L("Good Strategy Bad Strategy", "Good Strategy Bad Strategy"), author: "Richard Rumelt", pillar: .machiavelli, category: L("Strategie", "Strategy"), criticalNote: none)
        ]
    }()
}

// MARK: - 90-day programme

public struct ProgrammeTask: Identifiable, Hashable, Sendable {
    public let key: String
    public let week: Int
    public let title: L
    public var id: String { key }
}

public enum ProgrammeCatalog {
    public static let phaseFocus: [ProgrammeState.Phase: [L]] = [
        .foundation: [L("Persönliche Identität definieren", "Define personal identity"), L("Werte formulieren", "Formulate values"),
                      L("Morgenroutine etablieren", "Establish morning routine"), L("Abendroutine etablieren", "Establish evening routine"),
                      L("Regelmäßig lesen", "Read regularly"), L("Körperliche Aktivität etablieren", "Establish physical activity"),
                      L("Bewusstsein für eigene Entscheidungen entwickeln", "Develop awareness of your decisions")],
        .expansion: [L("Mut trainieren", "Train courage"), L("Strategische Entscheidungen treffen", "Make strategic decisions"),
                     L("Schwierige Aufgaben bewusst angehen", "Deliberately tackle difficult tasks"), L("Konzentration verbessern", "Improve concentration"),
                     L("Berufliche und intellektuelle Fähigkeiten ausbauen", "Expand professional and intellectual skills"), L("Langfristige Ziele konkretisieren", "Concretise long-term goals")],
        .mastery: [L("Selbstbeherrschung vertiefen", "Deepen self-control"), L("Nachhaltige Gewohnheiten festigen", "Consolidate sustainable habits"),
                   L("Langfristige Strategie überprüfen", "Review long-term strategy"), L("Führungsfähigkeit entwickeln", "Develop leadership"),
                   L("Erkenntnisse in konkrete Handlungen übersetzen", "Translate insights into concrete actions"), L("Eigenständiges Entwicklungssystem etablieren", "Establish an independent development system")]
    ]

    public static let tasks: [ProgrammeTask] = {
        let raw: [(Int, [L])] = [
            (1, [L("Identitätsfragen im Onboarding vollständig beantworten", "Answer all identity questions"), L("5–10 persönliche Werte auswählen und erläutern", "Select and explain 5–10 personal values"), L("Morgen-Check-in an mindestens 5 Tagen durchführen", "Do the morning check-in on at least 5 days")]),
            (2, [L("Persönliches Manifest formulieren", "Write your personal manifesto"), L("Abendreflexion an mindestens 5 Tagen durchführen", "Do the evening reflection on at least 5 days"), L("Ein Buch aus der Startbibliothek beginnen", "Start a book from the starter library")]),
            (3, [L("Lebensvision und 10-Jahres-Vision beschreiben", "Describe life vision and 10-year vision"), L("Dreimal Krafttraining oder Ausdauer", "Three strength or endurance sessions"), L("Eine wichtige Entscheidung im Entscheidungsjournal festhalten", "Record an important decision in the decision journal")]),
            (4, [L("Erstes Wochenreview abschließen", "Complete your first weekly review"), L("Charaktereigenschaften erstmals selbst einschätzen", "Self-assess your character traits for the first time"), L("Drei Erkenntnisse aus dem aktuellen Buch notieren", "Note three insights from your current book")]),
            (5, [L("Eine Mut-Herausforderung meistern", "Complete a courage challenge"), L("Ein vermiedenes Gespräch führen", "Have an avoided conversation"), L("5-Jahres-Vision mit Jahreszielen verknüpfen", "Link the 5-year vision with annual goals")]),
            (6, [L("Drei Deep-Work-Blöcke à 90 Minuten", "Three 90-minute deep-work blocks"), L("Für jedes aktive Ziel einen nächsten Schritt definieren", "Define a next step for every active goal"), L("Ein Thema außerhalb deines Fachgebiets studieren", "Study a topic outside your field")]),
            (7, [L("Stakeholder-Analyse für ein berufliches Vorhaben", "Stakeholder analysis for a professional initiative"), L("Eine Entscheidung mit Pre-Mortem-Analyse vorbereiten", "Prepare a decision with a pre-mortem analysis"), L("Kompetenzmatrix erstmals ausfüllen", "Fill in the competency matrix for the first time")]),
            (8, [L("Monatsreview abschließen", "Complete a monthly review"), L("Zielportfolio priorisieren und Überlast prüfen", "Prioritise goal portfolio and check overload"), L("Eine Erkenntnis in eine Gewohnheit oder Aufgabe übersetzen", "Turn an insight into a habit or task")]),
            (9, [L("Rückwärtsplanung: 10-Jahres-Vision bis Wochenziel verknüpfen", "Backward planning: link 10-year vision down to weekly goal"), L("Zwei Herausforderungen zur Selbstbeherrschung", "Two self-control challenges"), L("Einen Erfolg im Erfolgsjournal dokumentieren", "Document an achievement")]),
            (10, [L("Eine Führungsaufgabe bewusst übernehmen", "Deliberately take on a leadership task"), L("Feedback zu deiner Wirkung einholen", "Ask for feedback on your impact"), L("Ein Buch abschließen und reflektieren", "Finish and reflect on a book")]),
            (11, [L("Gewohnheiten mit niedriger Quote anpassen", "Adjust habits with low completion"), L("Entscheidung aus Woche 3 oder 7 überprüfen", "Review a decision from week 3 or 7"), L("Finanzielle Ziele und Szenario festhalten", "Record financial goals and a scenario")]),
            (12, [L("Quartalsreview mit Gap-Analyse", "Quarterly review with gap analysis"), L("Charakter-Selbsteinschätzung wiederholen", "Repeat character self-assessment"), L("Future Self mit Current Self vergleichen", "Compare future self with current self")]),
            (13, [L("90-Tage-Reflexion schreiben", "Write your 90-day reflection"), L("Persönliches Entwicklungssystem für die nächsten 90 Tage festlegen", "Define your development system for the next 90 days"), L("Manifest überarbeiten", "Revise your manifesto")])
        ]
        return raw.flatMap { week, titles in titles.enumerated().map { ProgrammeTask(key: "w\(LocalDay.pad(week, 2)).t\($0.offset + 1)", week: week, title: $0.element) } }
    }()

    public static func tasks(week: Int) -> [ProgrammeTask] { tasks.filter { $0.week == week } }
}
