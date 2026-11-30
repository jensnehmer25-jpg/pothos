import Foundation
import LocalAuthentication
import Observation
import PothosKit

/// Optional Face ID / passcode lock for the app and the finance area.
/// Note: this is a UI lock. Data at rest is protected by iOS data protection,
/// not by an additional encryption layer (see PRIVACY.md).
@MainActor
@Observable
final class AppLockManager {
    private(set) var isLocked = false
    private(set) var financeUnlocked = false
    private(set) var lastError: String?
    @ObservationIgnored private var backgroundedAt: Date?
    @ObservationIgnored private var isAuthenticating = false

    var biometryLabel: String {
        let ctx = LAContext()
        _ = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch ctx.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return String(localized: "Gerätecode")
        }
    }

    /// Whether the device can authenticate the owner (biometrics or passcode).
    var canAuthenticate: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func applyLaunchPolicy(settings: AppSettings) {
        isLocked = settings.appLockEnabled && canAuthenticate
    }

    func didEnterBackground() {
        backgroundedAt = Date()
        financeUnlocked = false
    }

    func willEnterForeground(settings: AppSettings) {
        guard settings.appLockEnabled, canAuthenticate, let since = backgroundedAt else { return }
        if Date().timeIntervalSince(since) >= Double(max(0, settings.autoLockMinutes)) * 60 {
            isLocked = true
        }
    }

    func unlock() async {
        if await authenticate(reason: String(localized: "PÓTHOS entsperren")) {
            isLocked = false
        }
    }

    func unlockFinance() async {
        if await authenticate(reason: String(localized: "Finanzdaten anzeigen")) {
            financeUnlocked = true
        }
    }

    func lockFinance() { financeUnlocked = false }

    /// Verifies the owner before enabling the lock (prevents lock-outs).
    func verifyForEnabling() async -> Bool {
        guard canAuthenticate else {
            lastError = String(localized: "Auf diesem Gerät ist kein Code bzw. keine Biometrie eingerichtet.")
            return false
        }
        return await authenticate(reason: String(localized: "App-Sperre aktivieren"))
    }

    private func authenticate(reason: String) async -> Bool {
        guard !isAuthenticating else { return false }
        isAuthenticating = true
        defer { isAuthenticating = false }
        let context = LAContext()
        context.localizedCancelTitle = String(localized: "Abbrechen")
        do {
            let ok = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            lastError = nil
            return ok
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }
}
