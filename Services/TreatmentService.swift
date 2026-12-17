import Foundation
import SwiftData

enum DoseConfirmationError: Error, Equatable {
    case alreadyConfirmed
    case notDueYet
    case removedFromCurrentSchedule
    case archivedTreatment
}

enum TreatmentValidationError: Error, Equatable {
    case emptyName
}

enum SnoozeError: Error, Equatable {
    case doseUnavailable
    case alreadyUsed
}

@MainActor
enum TreatmentService {
    static func validateSnooze(_ dose: Dose, at date: Date = .now) throws {
        guard !dose.medication.isArchived, dose.isIncludedInCurrentSchedule,
              dose.confirmedAt == nil, dose.scheduledAt <= date else {
            throw SnoozeError.doseUnavailable
        }
        guard !dose.snoozeUsed else { throw SnoozeError.alreadyUsed }
    }

    @discardableResult
    static func createMedication(
        name: String,
        firstDoseAt: Date,
        intervalHours: Int,
        durationDays: Int,
        in context: ModelContext,
        calendar: Calendar = .current
    ) throws -> Medication {
        let cleanedName = try validatedName(name)
        let scheduledDates = try DoseScheduler.schedule(
            firstDoseAt: firstDoseAt,
            intervalHours: intervalHours,
            durationDays: durationDays,
            calendar: calendar
        )
        let medication = Medication(
            name: cleanedName,
            firstDoseAt: firstDoseAt,
            intervalHours: intervalHours,
            durationDays: durationDays
        )
        context.insert(medication)
        for date in scheduledDates {
            context.insert(Dose(scheduledAt: date, medication: medication))
        }

        do {
            try context.save()
            return medication
        } catch {
            context.rollback()
            throw error
        }
    }

    static func updateMedication(
        _ medication: Medication,
        name: String,
        firstDoseAt: Date,
        intervalHours: Int,
        durationDays: Int,
        in context: ModelContext,
        calendar: Calendar = .current
    ) throws {
        let cleanedName = try validatedName(name)
        let scheduledDates = try DoseScheduler.schedule(
            firstDoseAt: firstDoseAt,
            intervalHours: intervalHours,
            durationDays: durationDays,
            calendar: calendar
        )
        let scheduledDateSet = Set(scheduledDates)
        let existingDates = Set(medication.doses.map(\.scheduledAt))

        for dose in medication.doses {
            dose.isIncludedInCurrentSchedule = scheduledDateSet.contains(dose.scheduledAt)
        }

        medication.name = cleanedName
        medication.firstDoseAt = firstDoseAt
        medication.intervalHours = intervalHours
        medication.durationDays = durationDays

        for date in scheduledDates where !existingDates.contains(date) {
            context.insert(Dose(scheduledAt: date, medication: medication))
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    static func confirmDose(_ dose: Dose, at date: Date = .now, in context: ModelContext) throws {
        guard !dose.medication.isArchived else { throw DoseConfirmationError.archivedTreatment }
        guard dose.isIncludedInCurrentSchedule else { throw DoseConfirmationError.removedFromCurrentSchedule }
        guard dose.confirmedAt == nil else { throw DoseConfirmationError.alreadyConfirmed }
        guard dose.scheduledAt <= date else { throw DoseConfirmationError.notDueYet }

        dose.confirmedAt = date
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    static func archiveMedication(_ medication: Medication, in context: ModelContext) throws {
        medication.isArchived = true
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private static func validatedName(_ name: String) throws -> String {
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedName.isEmpty else { throw TreatmentValidationError.emptyName }
        return cleanedName
    }
}
