import Foundation
import SwiftData

enum DoseStatus: String, Equatable, Sendable {
    case awaiting
    case pending
    case confirmed
}

@Model
final class Dose {
    @Attribute(.unique) var id: UUID
    var scheduledAt: Date
    var confirmedAt: Date?
    var isIncludedInCurrentSchedule: Bool
    var snoozeUsed: Bool
    var snoozeAlarmID: UUID?
    var snoozeAt: Date?
    var medication: Medication

    init(
        id: UUID = UUID(),
        scheduledAt: Date,
        confirmedAt: Date? = nil,
        isIncludedInCurrentSchedule: Bool = true,
        snoozeUsed: Bool = false,
        snoozeAlarmID: UUID? = nil,
        snoozeAt: Date? = nil,
        medication: Medication
    ) {
        self.id = id
        self.scheduledAt = scheduledAt
        self.confirmedAt = confirmedAt
        self.isIncludedInCurrentSchedule = isIncludedInCurrentSchedule
        self.snoozeUsed = snoozeUsed
        self.snoozeAlarmID = snoozeAlarmID
        self.snoozeAt = snoozeAt
        self.medication = medication
    }

    func status(at date: Date = .now) -> DoseStatus {
        if confirmedAt != nil { return .confirmed }
        return scheduledAt <= date ? .pending : .awaiting
    }
}
