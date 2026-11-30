import Foundation

/// Curated, editable starting content. Nothing here is a personal fact about
/// the user – all goals, values and assessments are entered by the user.
public enum SeedCatalog {

    public static let motto = L("Träume wie Alexander. Denke wie Aristoteles. Handle mit Entschlossenheit. Beherrsche dich wie Machiavelli.",
                                "Dream like Alexander. Think like Aristotle. Act with determination. Master yourself like Machiavelli.")

    public static let tagline = L("Dream with ambition. Think with reason. Act with determination. Master yourself.",
                                  "Dream with ambition. Think with reason. Act with determination. Master yourself.")

    public static let values: [L] = [
        L("Integrität", "Integrity"), L("Freiheit", "Freedom"), L("Wissen", "Knowledge"), L("Mut", "Courage"),
        L("Disziplin", "Discipline"), L("Loyalität", "Loyalty"), L("Verantwortung", "Responsibility"), L("Ehrgeiz", "Ambition"),
        L("Vernunft", "Reason"), L("Familie", "Family"), L("Freundschaft", "Friendship"), L("Unabhängigkeit", "Independence"),
        L("Gerechtigkeit", "Justice"), L("Selbstbeherrschung", "Self-control"), L("Großzügigkeit", "Generosity"), L("Verlässlichkeit", "Reliability")
    ]

    public static let manifestoDraft = L(
        """
        Ich übernehme Verantwortung für mein Leben.

        Ich lasse meine Entscheidungen nicht ausschließlich von Angst oder Bequemlichkeit bestimmen.

        Ich denke langfristig und handle bewusst.

        Ich halte mein Wort, auch gegenüber mir selbst.

        Ich suche Wissen, akzeptiere Kritik und überprüfe meine Überzeugungen.

        Ich strebe nach Größe, ohne meine Menschlichkeit zu verlieren.

        Ich entwickle Einfluss durch Kompetenz, Charakter und Vertrauen.

        Ich beherrsche meine Ambitionen, statt mich von ihnen beherrschen zu lassen.

        Ich messe mich an meinen Prinzipien und meinem Fortschritt, nicht ausschließlich an anderen Menschen.

        Ich werde durch meine täglichen Handlungen zu dem Menschen, der ich sein möchte.
        """,
        """
        I take responsibility for my life.

        I do not let my decisions be driven solely by fear or comfort.

        I think long-term and act deliberately.

        I keep my word, including to myself.

        I seek knowledge, accept criticism and examine my beliefs.

        I strive for greatness without losing my humanity.

        I build influence through competence, character and trust.

        I master my ambitions instead of letting them master me.

        I measure myself by my principles and my progress, not solely by other people.

        Through my daily actions I become the person I want to be.
        """)

    public struct AreaSeed: Sendable {
        public let key: String
        public let name: L
        public let details: L
        public let symbol: String
    }

    public static let lifeAreas: [AreaSeed] = [
        AreaSeed(key: "character", name: L("Charakter", "Character"), details: L("Integrität, Mut, Disziplin und persönliche Werte", "Integrity, courage, discipline and personal values"), symbol: "building.columns"),
        AreaSeed(key: "career", name: L("Karriere", "Career"), details: L("Berufliche Entwicklung, Verantwortung und Führung", "Professional development, responsibility and leadership"), symbol: "briefcase"),
        AreaSeed(key: "intellect", name: L("Intellekt", "Intellect"), details: L("Bildung, Wissen, Lesen und Sprachen", "Education, knowledge, reading and languages"), symbol: "book"),
        AreaSeed(key: "finance", name: L("Finanzen", "Finance"), details: L("Vermögensaufbau und finanzielle Unabhängigkeit", "Wealth building and financial independence"), symbol: "chart.line.uptrend.xyaxis"),
        AreaSeed(key: "health", name: L("Gesundheit", "Health"), details: L("Fitness, Kraft, Ausdauer und Regeneration", "Fitness, strength, endurance and recovery"), symbol: "heart"),
        AreaSeed(key: "relationships", name: L("Beziehungen", "Relationships"), details: L("Partnerschaft, Familie und Freundschaften", "Partnership, family and friendships"), symbol: "person.2"),
        AreaSeed(key: "influence", name: L("Einfluss", "Influence"), details: L("Netzwerk, Reputation und gesellschaftlicher Beitrag", "Network, reputation and contribution to society"), symbol: "network"),
        AreaSeed(key: "freedom", name: L("Freiheit", "Freedom"), details: L("Unabhängigkeit, Lebensgestaltung und Mobilität", "Independence, life design and mobility"), symbol: "sun.max"),
        AreaSeed(key: "experiences", name: L("Erfahrungen", "Experiences"), details: L("Reisen, Abenteuer und neue Perspektiven", "Travel, adventure and new perspectives"), symbol: "globe.europe.africa"),
        AreaSeed(key: "legacy", name: L("Vermächtnis", "Legacy"), details: L("Langfristige Wirkung und Beitrag für andere", "Long-term impact and contribution to others"), symbol: "tree")
    ]

    public struct HorizonSeed: Sendable {
        public let key: String
        public let name: L
        public let days: Int?
    }

    public static let horizons: [HorizonSeed] = [
        HorizonSeed(key: "life", name: L("Lebensvision", "Life vision"), days: nil),
        HorizonSeed(key: "y20", name: L("20-Jahres-Vision", "20-year vision"), days: 7305),
        HorizonSeed(key: "y10", name: L("10-Jahres-Vision", "10-year vision"), days: 3652),
        HorizonSeed(key: "y5", name: L("5-Jahres-Vision", "5-year vision"), days: 1826),
        HorizonSeed(key: "y3", name: L("3-Jahres-Ziele", "3-year goals"), days: 1096),
        HorizonSeed(key: "year", name: L("Jahresziele", "Annual goals"), days: 365),
        HorizonSeed(key: "quarter", name: L("Quartalsziele", "Quarterly goals"), days: 91),
        HorizonSeed(key: "month", name: L("Monatsziele", "Monthly goals"), days: 30),
        HorizonSeed(key: "week", name: L("Wochenziele", "Weekly goals"), days: 7),
        HorizonSeed(key: "day", name: L("Tagesziele", "Daily goals"), days: 1)
    ]

    public static let missionTemplates: [L] = [
        L("Heute konzentriere ich mich auf die Aufgabe mit dem größten langfristigen Nutzen.", "Today I focus on the task with the greatest long-term benefit."),
        L("Heute trainiere ich bewusst meine Fähigkeit, unter Druck gelassen zu bleiben.", "Today I consciously train my ability to stay calm under pressure."),
        L("Heute führe ich ein Gespräch, das ich bisher vermieden habe.", "Today I have a conversation I have been avoiding."),
        L("Heute investiere ich mindestens 30 Minuten in meine intellektuelle Entwicklung.", "Today I invest at least 30 minutes in my intellectual development."),
        L("Heute erledige ich das Wichtigste zuerst – bevor ich auf andere reagiere.", "Today I do the most important thing first – before reacting to others."),
        L("Heute höre ich mehr zu, als ich spreche, und verstehe die Interessen der anderen.", "Today I listen more than I speak and understand others' interests."),
        L("Heute halte ich jedes Versprechen, das ich gebe – auch die kleinen.", "Today I keep every promise I make – even the small ones."),
        L("Heute unterscheide ich konsequent zwischen dem, was ich kontrollieren kann, und dem, was nicht.", "Today I consistently separate what I can control from what I cannot."),
        L("Heute treffe ich eine aufgeschobene Entscheidung.", "Today I make a decision I have postponed."),
        L("Heute arbeite ich 90 Minuten ohne digitale Ablenkung an einer anspruchsvollen Aufgabe.", "Today I work 90 minutes without digital distraction on a demanding task."),
        L("Heute behandle ich meinen Körper als Fundament meiner Leistungsfähigkeit.", "Today I treat my body as the foundation of my performance."),
        L("Heute denke ich eine Entscheidung zwei Schritte weiter, bevor ich handle.", "Today I think a decision two steps ahead before acting."),
        L("Heute gestehe ich einen Fehler offen ein und lerne daraus.", "Today I openly admit a mistake and learn from it."),
        L("Heute stärke ich eine Beziehung, die mir wichtig ist.", "Today I strengthen a relationship that matters to me.")
    ]

    /// Reflective impulses written for PÓTHOS. They are inspired by the named
    /// traditions but are *not* quotations.
    public struct Impulse: Sendable {
        public let text: L
        public let inspiration: L
        public let pillar: Pillar
    }

    public static let impulses: [Impulse] = [
        Impulse(text: L("Unterscheide heute klar zwischen dem, was in deiner Macht liegt, und dem, was nicht. Investiere deine Energie nur in das Erste.", "Today, separate clearly what is within your power from what is not. Invest your energy only in the former."), inspiration: L("inspiriert von Epiktet", "inspired by Epictetus"), pillar: .aurelius),
        Impulse(text: L("Der Morgen ist der Moment, in dem du dich auf Widerstände vorbereitest – nicht, um ihnen auszuweichen, sondern um ihnen gelassen zu begegnen.", "The morning is when you prepare for resistance – not to avoid it, but to meet it calmly."), inspiration: L("inspiriert von Marc Aurel", "inspired by Marcus Aurelius"), pillar: .aurelius),
        Impulse(text: L("Tugend ist eine Haltung, die durch wiederholtes Handeln entsteht. Welche Handlung wiederholst du heute bewusst?", "Virtue is a disposition formed by repeated action. Which action will you repeat deliberately today?"), inspiration: L("inspiriert von Aristoteles", "inspired by Aristotle"), pillar: .aristotle),
        Impulse(text: L("Das rechte Maß liegt oft zwischen zwei Extremen: zwischen Tollkühnheit und Feigheit liegt Mut.", "The right measure often lies between two extremes: between recklessness and cowardice lies courage."), inspiration: L("inspiriert von Aristoteles’ Lehre der Mitte", "inspired by Aristotle's doctrine of the mean"), pillar: .aristotle),
        Impulse(text: L("Leben ist nicht zu kurz – wir verschwenden nur einen großen Teil davon. Wofür setzt du deine Stunden heute ein?", "Life is not too short – we merely waste much of it. What will you spend your hours on today?"), inspiration: L("inspiriert von Seneca", "inspired by Seneca"), pillar: .aurelius),
        Impulse(text: L("Große Vorhaben beginnen mit der Bereitschaft, bekannte Grenzen zu überschreiten – und der Disziplin, den Weg dorthin zu planen.", "Great undertakings begin with the willingness to cross known limits – and the discipline to plan the way there."), inspiration: L("inspiriert von Alexander", "inspired by Alexander"), pillar: .alexander),
        Impulse(text: L("Wer die Interessen aller Beteiligten versteht, kann Lösungen finden, die andere übersehen.", "Whoever understands the interests of everyone involved can find solutions others overlook."), inspiration: L("inspiriert von Machiavellis Realismus", "inspired by Machiavelli's realism"), pillar: .machiavelli),
        Impulse(text: L("Sieh die Welt, wie sie ist – nicht, wie du sie dir wünschst. Dann handle nach deinen Prinzipien.", "See the world as it is – not as you wish it to be. Then act according to your principles."), inspiration: L("inspiriert von Machiavelli", "inspired by Machiavelli"), pillar: .machiavelli),
        Impulse(text: L("Das beste Gefecht ist das, das durch gute Vorbereitung gar nicht erst nötig wird.", "The best battle is the one that good preparation makes unnecessary."), inspiration: L("inspiriert von Sunzi", "inspired by Sun Tzu"), pillar: .machiavelli),
        Impulse(text: L("Eine Reaktion ist eine Wahl. Gewinne zwischen Reiz und Antwort einen Atemzug Freiheit.", "A reaction is a choice. Win a breath of freedom between stimulus and response."), inspiration: L("Gedanke von PÓTHOS", "A PÓTHOS thought"), pillar: .aurelius),
        Impulse(text: L("Prüfe eine deiner Überzeugungen heute so, als müsstest du die Gegenposition verteidigen.", "Test one of your beliefs today as if you had to defend the opposite position."), inspiration: L("inspiriert von der sokratischen Methode", "inspired by the Socratic method"), pillar: .aristotle),
        Impulse(text: L("Gute Strategie benennt die eigentliche Herausforderung, wählt einen klaren Ansatz und folgt mit kohärenten Handlungen.", "Good strategy names the real challenge, chooses a clear approach and follows with coherent actions."), inspiration: L("inspiriert von Richard Rumelt", "inspired by Richard Rumelt"), pillar: .machiavelli),
        Impulse(text: L("Du entscheidest dich nicht einmal für ein Ziel – du entscheidest dich täglich wieder dafür.", "You do not choose a goal once – you choose it again every day."), inspiration: L("Gedanke von PÓTHOS", "A PÓTHOS thought"), pillar: .alexander),
        Impulse(text: L("Gewohnheiten sind Stimmen für die Identität, die du aufbaust. Wofür stimmst du heute?", "Habits are votes for the identity you are building. What do you vote for today?"), inspiration: L("inspiriert von James Clear", "inspired by James Clear"), pillar: .aurelius),
        Impulse(text: L("Tiefe Konzentration ist selten geworden – und gerade deshalb wertvoll.", "Deep concentration has become rare – and is therefore valuable."), inspiration: L("inspiriert von Cal Newport", "inspired by Cal Newport"), pillar: .aurelius),
        Impulse(text: L("Dein erster Eindruck ist ein Vorschlag, kein Urteil. Prüfe ihn, bevor du ihm folgst.", "Your first impression is a proposal, not a verdict. Examine it before you follow it."), inspiration: L("inspiriert von Daniel Kahneman", "inspired by Daniel Kahneman"), pillar: .aristotle),
        Impulse(text: L("Ruf entsteht aus vielen kleinen, verlässlichen Handlungen – und kann durch eine einzige unbedachte zerstört werden.", "Reputation emerges from many small, reliable actions – and can be destroyed by a single careless one."), inspiration: L("inspiriert von Baltasar Gracián", "inspired by Baltasar Gracián"), pillar: .machiavelli),
        Impulse(text: L("Ehrgeiz ohne Selbstbeherrschung wird zur Last; Selbstbeherrschung ohne Ehrgeiz zur Stagnation.", "Ambition without self-control becomes a burden; self-control without ambition becomes stagnation."), inspiration: L("Gedanke von PÓTHOS", "A PÓTHOS thought"), pillar: .machiavelli),
        Impulse(text: L("Was würdest du heute tun, wenn du sicher wüsstest, dass dein zukünftiges Ich dir dafür dankt?", "What would you do today if you knew your future self would thank you for it?"), inspiration: L("Gedanke von PÓTHOS", "A PÓTHOS thought"), pillar: .alexander),
        Impulse(text: L("Ein schlechter Tag ist eine Information, kein Urteil über dich.", "A bad day is information, not a verdict about you."), inspiration: L("Gedanke von PÓTHOS", "A PÓTHOS thought"), pillar: .aurelius)
    ]

    public static func impulse(for day: LocalDay) -> Impulse {
        impulses[Int(StableHash.fnv1a("impulse-" + day.string) % UInt64(impulses.count))]
    }

    // MARK: Habits

    public struct HabitSeed: Sendable {
        public let key: String
        public let name: L
        public let pillar: Pillar
        public let tracking: HabitTracking
        public let target: Double
        public let unit: L
        public let schedule: HabitSchedule
        public let details: L
        public let areaKey: String?
    }

    public static let habits: [HabitSeed] = [
        HabitSeed(key: "morningCheckIn", name: L("Morgen-Check-in", "Morning check-in"), pillar: .aurelius, tracking: .check, target: 1, unit: L("", ""), schedule: .daily,
                  details: L("Wird automatisch erfüllt, wenn du den Morgen-Check-in abschließt.", "Completed automatically when you finish the morning check-in."), areaKey: "character"),
        HabitSeed(key: "eveningReflection", name: L("Abendreflexion", "Evening reflection"), pillar: .aurelius, tracking: .check, target: 1, unit: L("", ""), schedule: .daily,
                  details: L("Wird automatisch erfüllt, wenn du die Abendreflexion abschließt.", "Completed automatically when you finish the evening reflection."), areaKey: "character"),
        HabitSeed(key: "reading", name: L("Mindestens 30 Minuten lesen", "Read at least 30 minutes"), pillar: .aristotle, tracking: .duration, target: 30, unit: L("Min.", "min"), schedule: .daily,
                  details: L("Lesezeit in Minuten.", "Reading time in minutes."), areaKey: "intellect"),
        HabitSeed(key: "deepWork", name: L("90 Minuten konzentriert arbeiten", "90 minutes of deep work"), pillar: .aurelius, tracking: .duration, target: 90, unit: L("Min.", "min"), schedule: .weekdays,
                  details: L("Konzentrierte Arbeit ohne digitale Ablenkung.", "Focused work without digital distraction."), areaKey: "career"),
        HabitSeed(key: "hardTask", name: L("Eine schwierige Aufgabe angehen", "Tackle a difficult task"), pillar: .alexander, tracking: .check, target: 1, unit: L("", ""), schedule: .weekdays,
                  details: L("Die Aufgabe, die du am liebsten aufschieben würdest.", "The task you would most like to postpone."), areaKey: "character"),
        HabitSeed(key: "insight", name: L("Eine neue Erkenntnis festhalten", "Record a new insight"), pillar: .aristotle, tracking: .check, target: 1, unit: L("", ""), schedule: .daily,
                  details: L("In der Wissensdatenbank oder im Journal.", "In the knowledge base or journal."), areaKey: "intellect"),
        HabitSeed(key: "strategy", name: L("Strategisches Denken trainieren", "Train strategic thinking"), pillar: .machiavelli, tracking: .check, target: 1, unit: L("", ""), schedule: .daily,
                  details: L("Z. B. Stakeholder analysieren, Optionen entwickeln, Konsequenzen durchdenken.", "E.g. analyse stakeholders, develop options, think through consequences."), areaKey: "career"),
        HabitSeed(key: "strength", name: L("Krafttraining", "Strength training"), pillar: .aurelius, tracking: .check, target: 1, unit: L("", ""), schedule: .perWeek(3),
                  details: L("Dreimal pro Woche.", "Three times per week."), areaKey: "health"),
        HabitSeed(key: "endurance", name: L("Ausdauertraining", "Endurance training"), pillar: .aurelius, tracking: .check, target: 1, unit: L("", ""), schedule: .perWeek(2),
                  details: L("Zweimal pro Woche.", "Twice per week."), areaKey: "health"),
        HabitSeed(key: "goalReview", name: L("Langfristige Ziele überprüfen", "Review long-term goals"), pillar: .alexander, tracking: .check, target: 1, unit: L("", ""), schedule: .perWeek(1),
                  details: L("Einmal pro Woche.", "Once per week."), areaKey: nil),
        HabitSeed(key: "network", name: L("Persönliches Netzwerk pflegen", "Nurture your network"), pillar: .machiavelli, tracking: .check, target: 1, unit: L("", ""), schedule: .perWeek(1),
                  details: L("Ein bewusster Kontakt pro Woche.", "One deliberate contact per week."), areaKey: "influence"),
        HabitSeed(key: "finances", name: L("Persönliche Finanzen überprüfen", "Review personal finances"), pillar: .machiavelli, tracking: .check, target: 1, unit: L("", ""), schedule: .perMonth(1),
                  details: L("Einmal pro Monat.", "Once per month."), areaKey: "finance")
    ]

    // MARK: Competencies (career)

    public static let competencies: [(key: String, name: L, category: L)] = [
        ("strategy", L("Strategisches Denken", "Strategic thinking"), L("Strategie", "Strategy")),
        ("stakeholders", L("Stakeholder-Management", "Stakeholder management"), L("Führung", "Leadership")),
        ("negotiation", L("Verhandlungskompetenz", "Negotiation"), L("Führung", "Leadership")),
        ("presence", L("Executive Presence", "Executive presence"), L("Wirkung", "Impact")),
        ("communication", L("Kommunikationsfähigkeit", "Communication"), L("Wirkung", "Impact")),
        ("leadership", L("Führungsfähigkeit", "Leadership"), L("Führung", "Leadership")),
        ("finance", L("Finanzverständnis", "Financial acumen"), L("Fachlich", "Functional")),
        ("orgDevelopment", L("Organisationsentwicklung", "Organisational development"), L("Fachlich", "Functional")),
        ("technology", L("Technologische Kompetenz", "Technology competence"), L("Fachlich", "Functional")),
        ("governance", L("Portfolio-Governance & Priorisierung", "Portfolio governance & prioritisation"), L("Fachlich", "Functional"))
    ]
}
