import Foundation
import SwiftData

@Model
final class Medication {
    @Attribute(.unique) var id: UUID
    var name: String
    var firstDoseAt: Date
    var intervalHours: Int
    var durationDays: Int
    var createdAt: Date
    var isArchived: Bool

    @Relationship(deleteRule: .cascade, inverse: \Dose.medication)
    var doses: [Dose] = []

    init(
        id: UUID = UUID(),
        name: String,
        firstDoseAt: Date,
        intervalHours: Int,
        durationDays: Int,
        createdAt: Date = .now,
        isArchived: Bool = false
    ) {
        self.id = id
        self.name = name
        self.firstDoseAt = firstDoseAt
        self.intervalHours = intervalHours
        self.durationDays = durationDays
        self.createdAt = createdAt
        self.isArchived = isArchived
    }

    var currentScheduleDoses: [Dose] {
        doses.filter(\.isIncludedInCurrentSchedule).sorted { $0.scheduledAt < $1.scheduledAt }
    }

    var confirmedDoseCount: Int {
        currentScheduleDoses.filter { $0.confirmedAt != nil }.count
    }

    var totalDoseCount: Int {
        currentScheduleDoses.count
    }

    var completionFraction: Double {
        guard totalDoseCount > 0 else { return 0 }
        return Double(confirmedDoseCount) / Double(totalDoseCount)
    }

    var isTreatmentComplete: Bool {
        totalDoseCount > 0 && confirmedDoseCount == totalDoseCount
    }
}
