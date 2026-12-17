import AlarmKit
import AppIntents
import SwiftData
import SwiftUI

struct DoseAlarmMetadata: AlarmMetadata, Codable, Hashable, Sendable {
    let doseID: String
    let isFollowUp: Bool
}

@MainActor
enum DoseAlarmService {
    static let followUpMessage = "Por favor, não esqueça de tomar seu medicamento. Cuide de você! ❤️"
    private static let syncWarningKey = "alarmSyncWarning"

    static func requestAuthorization() async throws -> AlarmManager.AuthorizationState {
        try await AlarmManager.shared.requestAuthorization()
    }

    static func schedule(for dose: Dose, at date: Date? = nil, followUp: Bool = false) async throws {
        let id = followUp ? (dose.snoozeAlarmID ?? UUID()) : dose.id
        let alertTitle: String
        if followUp {
            alertTitle = followUpMessage
        } else {
            alertTitle = "\(PhraseService.reminder()), \(dose.medication.name) ❤️"
        }

        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource(stringLiteral: alertTitle),
            stopButton: AlarmButton(
                text: "Silenciar",
                textColor: .white,
                systemImageName: "stop.circle"
            ),
            secondaryButton: AlarmButton(
                text: "Abrir ações",
                textColor: .white,
                systemImageName: "arrow.up.forward.app"
            ),
            secondaryButtonBehavior: .custom
        )
        let attributes = AlarmAttributes<DoseAlarmMetadata>(
            presentation: AlarmPresentation(alert: alert),
            metadata: DoseAlarmMetadata(doseID: dose.id.uuidString, isFollowUp: followUp),
            tintColor: Color(red: 0.78, green: 0.35, blue: 0.47)
        )
        let configuration: AlarmManager.AlarmConfiguration<DoseAlarmMetadata> = .alarm(
            schedule: .fixed(date ?? dose.scheduledAt),
            attributes: attributes,
            secondaryIntent: OpenDoseActionsIntent(doseID: dose.id.uuidString),
            sound: .default
        )
        _ = try await AlarmManager.shared.schedule(id: id, configuration: configuration)
    }

    static func cancel(_ id: UUID?) {
        guard let id else { return }
        try? AlarmManager.shared.cancel(id: id)
    }

    static func cancelAlarms(for dose: Dose) {
        cancel(dose.id)
        cancel(dose.snoozeAlarmID)
    }

    static func snooze(_ dose: Dose, in context: ModelContext, now: Date = .now) async throws {
        try TreatmentService.validateSnooze(dose, at: now)
        let id = UUID()
        let followUpAt = now.addingTimeInterval(15 * 60)
        dose.snoozeAlarmID = id
        do {
            try await schedule(for: dose, at: followUpAt, followUp: true)
            dose.snoozeAt = followUpAt
            dose.snoozeUsed = true
            try context.save()
        } catch {
            cancel(id)
            dose.snoozeAlarmID = nil
            dose.snoozeAt = nil
            dose.snoozeUsed = false
            throw error
        }
    }

    static func reconcile(_ medications: [Medication]) async {
        let manager = AlarmManager.shared
        guard manager.authorizationState == .authorized else {
            UserDefaults.standard.set("Ative a autorização de alarmes nos Ajustes para receber lembretes.", forKey: syncWarningKey)
            return
        }
        let current: [Alarm]
        do {
            current = try manager.alarms
        } catch {
            UserDefaults.standard.set("Não foi possível consultar os alarmes agendados. Tente novamente.", forKey: syncWarningKey)
            return
        }
        let desired = medications
            .filter { !$0.isArchived }
            .flatMap(\.doses)
            .filter { $0.isIncludedInCurrentSchedule && $0.confirmedAt == nil }
        let desiredIDs = Set(desired.flatMap { dose in
            dose.snoozeUsed ? [dose.snoozeAlarmID].compactMap { $0 } : [dose.id]
        })
        for alarm in current where !desiredIDs.contains(alarm.id) {
            try? manager.cancel(id: alarm.id)
        }
        for dose in desired {
            if dose.snoozeUsed {
                guard let id = dose.snoozeAlarmID,
                      !current.contains(where: { $0.id == id }),
                      let snoozeAt = dose.snoozeAt, snoozeAt > .now else { continue }
                do {
                    try await schedule(for: dose, at: snoozeAt, followUp: true)
                } catch {
                    UserDefaults.standard.set("Alguns lembretes não foram sincronizados. Confira o acesso a alarmes e o espaço disponível para alarmes no iOS.", forKey: syncWarningKey)
                    return
                }
            } else if dose.scheduledAt > .now,
                      !current.contains(where: { $0.id == dose.id }) {
                do {
                    try await schedule(for: dose)
                } catch {
                    UserDefaults.standard.set("Alguns lembretes não foram sincronizados. Confira o acesso a alarmes e o espaço disponível para alarmes no iOS.", forKey: syncWarningKey)
                    return
                }
            }
        }
        UserDefaults.standard.removeObject(forKey: syncWarningKey)
    }
}
