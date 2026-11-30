import SwiftUI
import UserNotifications
import PothosKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        NotificationService.registerCategories()
        Theme.configureAppearance()
        return true
    }
}

@main
struct PothosApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var boot = AppBoot()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if let container = boot.container {
                    RootView()
                        .environment(container.store)
                        .environment(container.router)
                        .environment(container.notifications)
                        .environment(container.lock)
                        .onChange(of: scenePhase) { _, phase in
                            switch phase {
                            case .active:
                                container.lock.willEnterForeground(settings: container.store.settings)
                                container.didBecomeActive()
                            case .background:
                                container.didEnterBackground()
                            default:
                                break
                            }
                        }
                        .onOpenURL { url in container.router.open(url.absoluteString) }
                } else {
                    StartupErrorView(message: boot.error ?? "", retry: { boot.start() })
                }
            }
            .tint(Theme.accent)
        }
    }
}

/// Shown if the database cannot be opened. Nothing is deleted automatically.
struct StartupErrorView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(Theme.caution)
            Text("Die Datenbank konnte nicht geöffnet werden")
                .font(.pothosTitle)
                .multilineTextAlignment(.center)
            Text("Deine Daten wurden nicht verändert. Starte die App neu. Bleibt der Fehler bestehen, findest du in INSTALLATION.md Hinweise zur Wiederherstellung aus einem Backup.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            ScrollView {
                Text(message).font(.caption.monospaced()).foregroundStyle(Theme.textSecondary).textSelection(.enabled)
            }
            .frame(maxHeight: 160)
            Button("Erneut versuchen", action: retry)
                .buttonStyle(.borderedProminent)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }
}
