import Foundation
import SwiftData
import Testing
@testable import UmDiaDeCadaVez

struct DoseConfirmationTests {
    @MainActor
    private func makeContext() throws -> (ModelContainer, ModelContext) {
        let schema = Schema([Medication.self, Dose.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return (container, ModelContext(container))
    }

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    @MainActor
    @Test func requiresExplicitConfirmationAndCompletesOnlyWhenAllDosesAreConfirmed() throws {
        let (container, context) = try makeContext()
        _ = container
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let medication = try TreatmentService.createMedication(
            name: "Tratamento de teste",
            firstDoseAt: start,
            intervalHours: 8,
            durationDays: 1,
            in: context,
            calendar: utcCalendar
        )
        let doses = medication.currentScheduleDoses

        #expect(doses.count == 3)
        #expect(doses[0].status(at: start.addingTimeInterval(-1)) == .awaiting)
        #expect(doses[0].status(at: start) == .pending)
        #expect(doses[0].confirmedAt == nil)
        #expect(medication.confirmedDoseCount == 0)
        #expect(!medication.isTreatmentComplete)
        #expect(throws: DoseConfirmationError.notDueYet) {
            try TreatmentService.confirmDose(doses[0], at: start.addingTimeInterval(-1), in: context)
        }

        let confirmationTime = start.addingTimeInterval(37)
        try TreatmentService.confirmDose(doses[0], at: confirmationTime, in: context)
        #expect(doses[0].status(at: confirmationTime) == .confirmed)
        #expect(doses[0].confirmedAt == confirmationTime)
        #expect(medication.confirmedDoseCount == 1)
        #expect(!medication.isTreatmentComplete)
        #expect(throws: DoseConfirmationError.alreadyConfirmed) {
            try TreatmentService.confirmDose(doses[0], at: confirmationTime, in: context)
        }

        try TreatmentService.confirmDose(doses[1], at: doses[1].scheduledAt, in: context)
        #expect(medication.confirmedDoseCount == 2)
        #expect(!medication.isTreatmentComplete)
        try TreatmentService.confirmDose(doses[2], at: doses[2].scheduledAt, in: context)
        #expect(medication.confirmedDoseCount == 3)
        #expect(medication.totalDoseCount == 3)
        #expect(medication.completionFraction == 1)
        #expect(medication.isTreatmentComplete)
    }

    @MainActor
    @Test func editingSchedulePreservesConfirmedHistoryAndRecalculatesProgress() throws {
        let (container, context) = try makeContext()
        _ = container
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let medication = try TreatmentService.createMedication(
            name: "Tratamento de teste",
            firstDoseAt: start,
            intervalHours: 8,
            durationDays: 1,
            in: context,
            calendar: utcCalendar
        )
        let firstDose = medication.currentScheduleDoses[0]
        try TreatmentService.confirmDose(firstDose, at: start, in: context)

        try TreatmentService.updateMedication(
            medication,
            name: "Tratamento atualizado",
            firstDoseAt: start,
            intervalHours: 12,
            durationDays: 1,
            in: context,
            calendar: utcCalendar
        )

        #expect(medication.name == "Tratamento atualizado")
        #expect(medication.totalDoseCount == 2)
        #expect(medication.confirmedDoseCount == 1)
        #expect(firstDose.confirmedAt == start)
        #expect(medication.doses.count == 4)
        #expect(medication.doses.filter { !$0.isIncludedInCurrentSchedule }.count == 2)
    }

    @MainActor
    @Test func archivingRetainsDoseHistoryAndPreventsFurtherConfirmations() throws {
        let (container, context) = try makeContext()
        _ = container
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let medication = try TreatmentService.createMedication(
            name: "Tratamento de teste",
            firstDoseAt: start,
            intervalHours: 8,
            durationDays: 1,
            in: context,
            calendar: utcCalendar
        )
        let doseCountBeforeArchive = medication.doses.count
        try TreatmentService.archiveMedication(medication, in: context)

        #expect(medication.isArchived)
        #expect(medication.doses.count == doseCountBeforeArchive)
        #expect(throws: DoseConfirmationError.archivedTreatment) {
            try TreatmentService.confirmDose(medication.currentScheduleDoses[0], at: start, in: context)
        }
    }

    @MainActor
    @Test func snoozeIsAllowedOnlyOnceForADueUnconfirmedDose() throws {
        let (container, context) = try makeContext()
        _ = container
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let medication = try TreatmentService.createMedication(
            name: "Tratamento de teste",
            firstDoseAt: start,
            intervalHours: 8,
            durationDays: 1,
            in: context,
            calendar: utcCalendar
        )
        let dose = medication.currentScheduleDoses[0]

        #expect(throws: SnoozeError.doseUnavailable) {
            try TreatmentService.validateSnooze(dose, at: start.addingTimeInterval(-1))
        }
        try TreatmentService.validateSnooze(dose, at: start)
        dose.snoozeUsed = true
        try context.save()
        #expect(throws: SnoozeError.alreadyUsed) {
            try TreatmentService.validateSnooze(dose, at: start.addingTimeInterval(900))
        }
    }
}
