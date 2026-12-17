import Foundation

enum DoseSchedulingError: Error, Equatable {
    case invalidInterval
    case invalidDuration
    case intervalOverflow
    case invalidEndDate
    case invalidDateSequence
}

enum DoseScheduler {
    /// Builds an exclusive-end schedule. Dose spacing is elapsed time in exact
    /// interval-hour multiples; treatment duration is measured in local calendar days.
    static func schedule(
        firstDoseAt: Date,
        intervalHours: Int,
        durationDays: Int,
        calendar: Calendar = .current
    ) throws -> [Date] {
        guard intervalHours > 0 else { throw DoseSchedulingError.invalidInterval }
        guard durationDays > 0 else { throw DoseSchedulingError.invalidDuration }

        let (intervalSeconds, overflow) = intervalHours.multipliedReportingOverflow(by: 3_600)
        guard !overflow else { throw DoseSchedulingError.intervalOverflow }

        guard let endDate = calendar.date(byAdding: .day, value: durationDays, to: firstDoseAt),
              endDate > firstDoseAt else {
            throw DoseSchedulingError.invalidEndDate
        }

        var dates: [Date] = []
        var sequence = 0
        while true {
            let elapsedSeconds = Double(sequence) * Double(intervalSeconds)
            guard elapsedSeconds.isFinite else { throw DoseSchedulingError.invalidDateSequence }

            let doseDate = firstDoseAt.addingTimeInterval(elapsedSeconds)
            guard doseDate.timeIntervalSinceReferenceDate.isFinite else {
                throw DoseSchedulingError.invalidDateSequence
            }
            if doseDate >= endDate { break }
            if let previousDate = dates.last, doseDate <= previousDate {
                throw DoseSchedulingError.invalidDateSequence
            }
            dates.append(doseDate)

            let (nextSequence, sequenceOverflow) = sequence.addingReportingOverflow(1)
            guard !sequenceOverflow else { throw DoseSchedulingError.invalidDateSequence }
            sequence = nextSequence
        }

        guard !dates.isEmpty else { throw DoseSchedulingError.invalidDateSequence }
        return dates
    }
}
