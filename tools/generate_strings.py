"""Builds Pothos/Resources/Localizable.xcstrings (String Catalog).

German is the development language. The script extracts literal UI keys from
SwiftUI initialisers and String(localized:) calls and adds English
translations for the core vocabulary below. Keys with interpolation are
added automatically by Xcode at build time (SWIFT_EMIT_LOC_STRINGS = YES).

Usage: python3 tools/generate_strings.py
"""
import glob, json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Pothos", "Resources", "Localizable.xcstrings")

EN = {
    # Navigation & hubs
    "Heute": "Today", "Strategie": "Strategy", "Entwicklung": "Development", "Bibliothek": "Library", "Chronik": "Chronicle",
    "Einstellungen": "Settings", "Gewohnheiten": "Habits", "Charakter": "Character", "Herausforderungen": "Challenges",
    "Journal": "Journal", "Reviews": "Reviews", "Analytik": "Analytics", "Mentor": "Mentor", "Aufgaben": "Tasks",
    "Ziel-Portfolio": "Goal portfolio", "Strategische Roadmap": "Strategic roadmap", "Meilensteine": "Milestones",
    "Priorisierung": "Prioritisation", "Identität": "Identity", "Werte": "Values", "Manifest": "Manifesto",
    "Lebensbereiche": "Life areas", "Zeithorizonte": "Time horizons", "Entscheidungen": "Decisions", "Finanzen": "Finance",
    "Karriere & Führung": "Career & leadership", "Körper": "Body", "Future Self": "Future self", "Wiederholung": "Review",
    "Check-in-Verlauf": "Check-in history", "An diesem Tag": "On this day", "Pausen": "Pauses", "Daten": "Data",
    "Datenschutz": "Privacy", "Erinnerungen": "Reminders", "Profil": "Profile", "90-Tage-Programm": "90-day programme",
    "Vision": "Vision", "Ziele": "Goals", "Fundament": "Foundation", "Domänen": "Domains",
    # Common actions
    "Sichern": "Save", "Abbrechen": "Cancel", "Fertig": "Done", "Schließen": "Close", "Bearbeiten": "Edit", "Löschen": "Delete",
    "Hinzufügen": "Add", "Weiter": "Next", "Zurück": "Back", "Beginnen": "Begin", "Abschließen": "Complete", "Rückgängig": "Undo",
    "Festlegen": "Set", "Ändern": "Change", "Öffnen": "Open", "Ansehen": "View", "Erneut versuchen": "Try again",
    "Archivieren": "Archive", "Reaktivieren": "Reactivate", "Entsperren": "Unlock", "Annehmen": "Accept", "Gemeistert": "Mastered",
    "Nicht heute": "Not today", "Neu starten": "Restart", "Pausieren": "Pause", "Fortsetzen": "Continue", "Übernehmen": "Apply",
    "Schreiben": "Write", "Alles": "All", "Weniger": "Less", "Ausblenden": "Hide", "OK": "OK", "Gute Nacht": "Good night",
    "Start": "Start", "Stopp": "Stop", "Later": "Later", "Später": "Later",
    # Dashboard
    "Morgenritual": "Morning ritual", "Abendreflexion": "Evening reflection", "Morgen-Check-in": "Morning check-in",
    "Abend-Check-in": "Evening check-in", "Tagesmission": "Daily mission", "Die drei wichtigsten Ziele": "The three most important goals",
    "Gewohnheiten heute": "Habits today", "Lesen": "Reading", "Anstehende Meilensteine": "Upcoming milestones",
    "Fällige Aufgaben": "Due tasks", "Mein Manifest": "My manifesto", "Impuls": "Impulse", "Tagesnotiz": "Day note", "Fokus": "Focus",
    "Wochenpriorität": "Weekly priority", "Quartalsziel": "Quarterly goal", "Nächste Handlung mit hoher Wirkung": "Next high-impact action",
    "Herausforderung des Tages": "Challenge of the day", "Herausforderung der Woche": "Challenge of the week",
    "Guten Morgen": "Good morning", "Guten Tag": "Good afternoon", "Guten Abend": "Good evening",
    "Journaleintrag": "Journal entry", "Erkenntnis festhalten": "Capture insight", "Schnell erfassen": "Quick capture",
    "Prioritäten": "Priorities", "Meine Mission für heute": "My mission for today", "Vorlagen": "Templates",
    "Energie, Tagesmission und drei Prioritäten – zwei Minuten.": "Energy, daily mission and three priorities – two minutes.",
    "Was hat dich heute deinem zukünftigen Ich nähergebracht?": "What brought you closer to your future self today?",
    "Welche Haltung oder Handlung soll diesen Tag prägen?": "Which attitude or action should shape this day?",
    "Was ist heute wirklich wichtig?": "What really matters today?", "Kein Ziel": "No goal", "Dient dem Ziel": "Serves the goal",
    # Check-ins
    "Version": "Version", "Wie geht es dir?": "How are you?", "Energielevel": "Energy level", "Befinden": "Mood",
    "Aus Vorlage wählen": "Choose from template", "Charaktereigenschaft des Tages": "Trait of the day", "Eigenschaft": "Trait",
    "Keine": "None", "Bilanz": "Balance", "Prioritäten von heute": "Today's priorities", "Tag bewerten (1–10)": "Rate the day (1–10)",
    "Reflexion gespeichert": "Reflection saved", "Morgen": "Morning", "Abend": "Evening", "Nachtragen": "Add later",
    "Subjektive Selbsteinschätzung – keine wissenschaftliche Persönlichkeitsmessung.": "Subjective self-assessment – not a scientific personality measurement.",
    # Habits
    "Gewohnheit": "Habit", "Name": "Name", "Philosophische Säule": "Philosophical pillar", "Erfassung": "Tracking", "Art": "Type",
    "Richtung": "Direction", "Rhythmus": "Rhythm", "Frequenz": "Frequency", "Erinnerung": "Reminder", "Tägliche Erinnerung": "Daily reminder",
    "Verknüpfungen": "Links", "Neue Gewohnheit": "New habit", "Gewohnheit bearbeiten": "Edit habit", "Tag": "Day", "Notiz": "Note",
    "Optional": "Optional", "Als erledigt markieren": "Mark as done", "Bewusst auslassen (neutral)": "Consciously skip (neutral)",
    "Eintrag entfernen": "Remove entry", "Kalender (26 Wochen)": "Calendar (26 weeks)", "Letzte Einträge": "Recent entries",
    "Historie der Vorgaben": "Target history", "Details": "Details", "Pause planen": "Plan a pause", "Grund": "Reason",
    "Pause": "Pause", "Bewusst auslassen": "Consciously skip", "Wert erfassen …": "Record value …",
    # Strategy & goals
    "Ziel": "Goal", "Zieltyp": "Goal type", "Status": "Status", "Einordnung": "Classification", "Rückwärtsplanung": "Backward planning",
    "Zeitraum": "Period", "Messung": "Measurement", "Nächster konkreter Schritt": "Next concrete step", "Risiken & Hindernisse": "Risks & obstacles",
    "Neues Ziel": "New goal", "Ziel bearbeiten": "Edit goal", "Zirkuläre Verknüpfung": "Circular link", "Dient dem langfristigen Ziel": "Serves the long-term goal",
    "Nächster Schritt": "Next step", "Ziel als überprüft markieren": "Mark goal as reviewed", "Fortschritt aktualisieren": "Update progress",
    "Unterziele": "Sub-goals", "Unterziel anlegen": "Create sub-goal", "Abhängigkeiten": "Dependencies", "Verknüpft": "Linked",
    "Historie": "History", "Ziel löschen": "Delete goal", "Ziel löschen?": "Delete goal?", "Meilenstein": "Milestone", "Erreicht": "Reached",
    "Offen": "Open", "Hierarchie": "Hierarchy", "Gantt": "Gantt", "Darstellung": "View", "Abgeschlossene anzeigen": "Show completed",
    "Gewichtungen": "Weights", "Vorgeschlagene Reihenfolge": "Suggested order", "Ansicht": "View", "Aktiv": "Active",
    "Überfällig": "Overdue", "Gefährdet": "At risk", "Ohne Schritt": "No next step", "Archiv": "Archive", "Filter": "Filter",
    "Filter zurücksetzen": "Reset filters", "Weitere Kriterien": "More criteria", "Score": "Score",
    "Current Self": "Current self", "Ziele dieses Horizonts": "Goals of this horizon", "Frühere Fassungen": "Previous versions",
    "Nach Lebensbereichen": "By life area", "Zukunftshorizont": "Future horizon", "Bitte wählen": "Please choose",
    "Lücken-Analyse sichern": "Save gap analysis", "Was ist noch erforderlich?": "What is still required?",
    "Neue Fassung sichern": "Save new version", "Verlauf": "History", "Auswählen": "Select", "Eigener Wert": "Custom value",
    "Täglich im Dashboard anzeigen": "Show daily on dashboard", "Startentwurf einfügen": "Insert starter draft",
    "Diese Fassung wiederherstellen": "Restore this version", "Bereich hinzufügen": "Add area", "Symbol": "Symbol",
    "Archiviert": "Archived", "Eigener Horizont": "Custom horizon",
    # Development
    "Tägliche Disziplin": "Daily discipline", "Körper & Geist": "Body & mind", "Selbsteinschätzung": "Self-assessment",
    "Ausgangszustand": "Baseline", "Zielzustand": "Target state", "Erste Selbsteinschätzung": "First self-assessment",
    "Alle Eigenschaften neu einschätzen": "Reassess all traits", "Einschätzung sichern": "Save assessment",
    "Subjektive Selbsteinschätzung": "Subjective self-assessment", "Persönliche Ausarbeitung": "Personal elaboration",
    "Vorschläge": "Suggestions", "Vorschlag": "Suggestion", "Eigene Herausforderung": "Custom challenge", "Kategorie": "Category",
    "Fokus der Phase": "Phase focus", "Programm heute starten": "Start programme today", "Programm neu starten?": "Restart programme?",
    "Reflexion sichern": "Save reflection", "Training erfassen": "Log workout", "Körperwerte erfassen": "Log body data",
    "Trainings": "Workouts", "Training": "Workout", "Körperwerte": "Body data", "Körpergewicht": "Body weight",
    "Mentor aktiv": "Mentor active", "Neue Aufgabe": "New task", "Erledigte anzeigen": "Show completed", "Aufgabe": "Task", "Erledigt": "Done",
    # Library & knowledge
    "Bücher": "Books", "Wissen": "Knowledge", "Statistik": "Statistics", "Buch hinzufügen": "Add book", "Manuell eingeben": "Enter manually",
    "In Open Library suchen": "Search Open Library", "ISBN-Barcode scannen": "Scan ISBN barcode", "Ergebnisse": "Results",
    "Buchsuche (optional, online)": "Book search (optional, online)", "Titel, Autor oder ISBN": "Title, author or ISBN",
    "Buch": "Book", "Titel": "Title", "Autor": "Author", "Format": "Format", "Lesestatus": "Reading status", "Metadaten": "Metadata",
    "ISBN": "ISBN", "Sprache": "Language", "Kritische Einordnung": "Critical note", "Cover wählen": "Choose cover",
    "Cover entfernen": "Remove cover", "Lesesession": "Reading session", "Reflexion": "Reflection",
    "Zusammenfassung & Umsetzung": "Summary & implementation", "Reflexion nach dem Lesen": "Reflection after reading",
    "Buch löschen": "Delete book", "Timer": "Timer", "Fortschritt": "Progress", "Ende des Buches erreicht": "End of book reached",
    "Abschließen & reflektieren": "Complete & reflect", "Handlung ableiten": "Derive action",
    "Ziel aus der Handlung erstellen": "Create goal from action", "Gewohnheit daraus ableiten": "Derive habit",
    "Als Aufgabe übernehmen": "Adopt as task", "Lesezeit": "Reading time", "Abgeschlossene Bücher pro Monat": "Books finished per month",
    "Volltextsuche": "Full-text search", "Nur Favoriten": "Favourites only", "Alle Arten": "All types",
    "Als Markdown exportieren": "Export as Markdown", "Tags": "Tags", "Favorit": "Favourite", "Erneut betrachten": "Revisit",
    "Ziel daraus erstellen": "Create goal", "Aufgabe daraus erstellen": "Create task", "Wissen → Handlung": "Knowledge → action",
    "Betrachtet": "Reviewed", "Keine weitere Wiederholung": "No further review", "In Wissensdatenbank übernehmen": "Add to knowledge base",
    "Tag hinzufügen": "Add tag",
    # Chronicle
    "Zeitleiste": "Timeline", "Kalender": "Calendar", "Neuer Eintrag": "New entry", "Bilder": "Images", "Bilder hinzufügen": "Add images",
    "Kein Favorit": "Not a favourite", "Als Favorit markieren": "Mark as favourite", "Als Markdown teilen": "Share as Markdown",
    "Automatisch aggregiert": "Automatically aggregated", "Review abschließen": "Complete review", "Entwurf sichern": "Save draft",
    "Weitere Priorität": "Additional priority", "Jahresbericht ansehen": "View annual report", "Export fehlgeschlagen": "Export failed",
    "Als PDF exportieren": "Export as PDF", "Jahresreview bearbeiten": "Edit annual review", "Säulen-Scores": "Pillar scores",
    "Berechnung": "Calculation", "Benutzerdefinierter Zeitraum": "Custom period", "Radar-Diagramm öffnen": "Open radar chart",
    # Decisions, career, finance
    "Entscheidung": "Decision", "Entscheidungstitel": "Decision title", "Bereich": "Section", "Analyse": "Analysis", "Optionen": "Options",
    "Modelle": "Models", "Review": "Review", "Einschätzung": "Assessment", "Reversibilität": "Reversibility", "Neue Option": "New option",
    "Neues Kriterium": "New criterion", "Kriterium": "Criterion", "Option": "Option", "Pro": "Pro", "Contra": "Con",
    "Gewählte Option": "Chosen option", "Letzte Option entfernen": "Remove last option", "Ursprüngliche Erwartung": "Original expectation",
    "Erwartet": "Expected", "Alle Entscheidungen": "All decisions", "Review fällig": "Review due", "Neue Entscheidung": "New decision",
    "Kompetenzen": "Competencies", "Erfolge": "Achievements", "Weiterbildung": "Training", "Berufliche Ziele": "Professional goals",
    "Kompetenz": "Competency", "Erfolg": "Achievement", "Erfolg dokumentieren": "Document achievement", "Anbieter": "Provider",
    "Finanzdaten sind geschützt": "Financial data is protected", "Vermögensentwicklung": "Net worth development",
    "Vermögensstand erfassen": "Record net worth", "Finanzielle Unabhängigkeit": "Financial independence", "Finanzielle Ziele": "Financial goals",
    "Finanzziel hinzufügen": "Add financial goal", "Szenariorechner": "Scenario calculator", "Vermögensstände": "Net worth records",
    "Vermögensstand": "Net worth record", "Nettovermögen": "Net worth", "Finanzziel": "Financial goal", "Eingezahlt": "Contributed",
    # Settings & onboarding
    "Darstellung": "Appearance", "Erscheinungsbild": "Appearance", "Sprache der Inhalte": "Content language", "Woche beginnt am": "Week starts on",
    "Montag": "Monday", "Sonntag": "Sunday", "Dashboard": "Dashboard", "Manifest anzeigen": "Show manifesto",
    "Philosophischer Impuls": "Philosophical impulse", "Standard-Check-in": "Default check-in", "Persönlicher Mentor": "Personal mentor",
    "Online-Buchsuche (Open Library)": "Online book search (Open Library)", "Activity Index anzeigen": "Show activity index",
    "Priorisierung von Zielen": "Goal prioritisation", "Apple Health (optional)": "Apple Health (optional)",
    "Startgewohnheiten ergänzen": "Add starter habits", "Kuratierte Startbibliothek ergänzen": "Add curated starter library",
    "Person": "Person", "Beruf": "Profession", "Leitmotiv": "Motto", "Interessen": "Interests", "Kontext": "Context",
    "Standard-Leitmotiv einsetzen": "Use default motto", "Benachrichtigungen erlaubt": "Notifications allowed",
    "In iOS deaktiviert": "Disabled in iOS", "iOS-Einstellungen öffnen": "Open iOS settings", "Benachrichtigungen erlauben": "Allow notifications",
    "Testbenachrichtigung senden (in 5 Sek.)": "Send test notification (in 5 s)", "Eigene Erinnerungen": "Custom reminders",
    "Aktuell geplant": "Currently scheduled", "Wochentag": "Weekday", "Erinnerung hinzufügen": "Add reminder", "Wiederholung": "Repeat",
    "Automatisch sperren nach": "Auto-lock after", "Sofort": "Immediately", "Finanzdaten zusätzlich schützen": "Additionally protect finance data",
    "Sichtschutz im App-Switcher": "Privacy screen in app switcher", "Grundsätze": "Principles",
    "Backup importieren …": "Import backup …", "Vollständiges Backup exportieren (JSON)": "Export full backup (JSON)",
    "Automatisches lokales Backup (täglich)": "Automatic local backup (daily)", "Tabellen (CSV)": "Tables (CSV)", "Texte (Markdown)": "Texts (Markdown)",
    "Wissensdatenbank": "Knowledge base", "Erfolgsjournal": "Achievement journal", "Beispieldaten": "Sample data",
    "Beispieldaten importieren": "Import sample data", "Alle Daten löschen …": "Delete all data …", "Alle Daten löschen?": "Delete all data?",
    "Endgültig löschen": "Delete permanently", "Hinweis": "Note", "Import prüfen": "Review import", "Backup": "Backup", "Modus": "Mode",
    "Zusammenführen": "Merge", "Ersetzen": "Replace", "Lokale Backups": "Local backups", "Jetzt lokales Backup erstellen": "Create local backup now",
    "Teilen / Exportieren": "Share / export", "Wiederherstellen …": "Restore …", "Define Your Destiny": "Define Your Destiny",
    "Überspringen – später einrichten": "Skip – set up later", "Später fortsetzen": "Continue later", "Uhrzeiten": "Times",
    "Startgewohnheiten": "Starter habits", "Persönliches Leitmotiv": "Personal motto", "Vorname und Name": "First and last name",
    "Startentwurf übernehmen": "Adopt starter draft", "Leeren": "Clear",
    "Die Datenbank konnte nicht geöffnet werden": "The database could not be opened",
}

KEY_PATTERNS = [
    r'\b(?:Text|Button|Label|Section|Toggle|Picker|Stepper|NavigationLink|TextField|LabeledContent|DisclosureGroup|Menu)\(\s*"((?:[^"\\]|\\.)*)"',
    r'\.navigationTitle\(\s*"((?:[^"\\]|\\.)*)"',
    r'\.alert\(\s*"((?:[^"\\]|\\.)*)"',
    r'\.confirmationDialog\(\s*"((?:[^"\\]|\\.)*)"',
    r'String\(localized:\s*"((?:[^"\\]|\\.)*)"',
    r'\.searchable\([^)]*prompt:\s*"((?:[^"\\]|\\.)*)"',
]

keys = set()
for path in glob.glob(os.path.join(ROOT, "Pothos", "**", "*.swift"), recursive=True):
    src = open(path, encoding="utf-8").read()
    for pattern in KEY_PATTERNS:
        for m in re.finditer(pattern, src):
            k = m.group(1)
            if "\\(" in k or not k.strip() or not re.search(r"[A-Za-zÄÖÜäöüß]", k):
                continue
            keys.add(k.encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8") if "\\" in k else k)

strings = {}
for k in sorted(keys):
    entry = {}
    if k in EN:
        entry = {"localizations": {"en": {"stringUnit": {"state": "translated", "value": EN[k]}}}}
    strings[k] = entry

catalog = {"sourceLanguage": "de", "strings": strings, "version": "1.0"}
with open(OUT, "w", encoding="utf-8") as f:
    json.dump(catalog, f, ensure_ascii=False, indent=2, sort_keys=True)
translated = sum(1 for v in strings.values() if v)
print(f"{len(strings)} keys, {translated} with English translation -> {os.path.relpath(OUT, ROOT)}")
