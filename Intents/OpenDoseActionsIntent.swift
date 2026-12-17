import AppIntents
import Foundation

struct OpenDoseActionsIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Abrir ações da dose"

    @Parameter(title: "Identificador da dose")
    var doseID: String

    init() { doseID = "" }

    init(doseID: String) { self.doseID = doseID }

    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(doseID, forKey: "pendingDoseActionID")
        return .result()
    }
}
