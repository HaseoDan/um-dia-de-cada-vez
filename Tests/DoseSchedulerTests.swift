import Foundation
import Testing
@testable import UmDiaDeCadaVez

struct DoseSchedulerTests {
    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private var referenceDose: Date {
        utcCalendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 6))!
    }

    @Test func expectedDoseCountsForSevenDays() throws {
        let examples = [(hours: 8, count: 21), (hours: 6, count: 28), (hours: 12, count: 14), (hours: 24, count: 7)]

        for example in examples {
            let dates = try DoseScheduler.schedule(
                firstDoseAt: referenceDose,
                intervalHours: example.hours,
                durationDays: 7,
                calendar: utcCalendar
            )
            #expect(dates.count == example.count)
        }
    }

    @Test func excludesDoseExactlyAtExclusiveEnd() throws {
        let dates = try DoseScheduler.schedule(
            firstDoseAt: referenceDose,
            intervalHours: 24,
            durationDays: 7,
            calendar: utcCalendar
        )
        let endDate = utcCalendar.date(byAdding: .day, value: 7, to: referenceDose)!

        #expect(dates.count == 7)
        #expect(dates.allSatisfy { $0 < endDate })
        #expect(dates.last != endDate)
    }

    @Test func intervalsRemainExactAcrossMidnightMonthAndYear() throws {
        let start = utcCalendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 20))!
        let dates = try DoseScheduler.schedule(
            firstDoseAt: start,
            intervalHours: 6,
            durationDays: 2,
            calendar: utcCalendar
        )
        let januaryFirst = utcCalendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 2))!

        #expect(dates.count == 8)
        #expect(dates[1] == januaryFirst)
        for pair in zip(dates, dates.dropFirst()) {
            #expect(pair.1.timeIntervalSince(pair.0) == 6 * 3_600)
        }
    }

    @Test func durationUsesLocalCalendarAcrossLeapDay() throws {
        let start = utcCalendar.date(from: DateComponents(year: 2028, month: 2, day: 28, hour: 6))!
        let dates = try DoseScheduler.schedule(
            firstDoseAt: start,
            intervalHours: 24,
            durationDays: 3,
            calendar: utcCalendar
        )
        let leapDayDose = utcCalendar.date(from: DateComponents(year: 2028, month: 2, day: 29, hour: 6))!
        let marchDose = utcCalendar.date(from: DateComponents(year: 2028, month: 3, day: 1, hour: 6))!

        #expect(dates.count == 3)
        #expect(dates[1] == leapDayDose)
        #expect(dates[2] == marchDose)
    }

    @Test func elapsedIntervalsStayExactAcrossDaylightSavingTransition() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 3, day: 7, hour: 6))!
        let endDate = calendar.date(byAdding: .day, value: 2, to: start)!
        let dates = try DoseScheduler.schedule(
            firstDoseAt: start,
            intervalHours: 8,
            durationDays: 2,
            calendar: calendar
        )

        #expect(dates.count == 6)
        #expect(dates.allSatisfy { $0 < endDate })
        for pair in zip(dates, dates.dropFirst()) {
            #expect(pair.1.timeIntervalSince(pair.0) == 8 * 3_600)
        }
    }

    @Test func rejectsNonPositiveAndOverflowingIntervals() {
        #expect(throws: DoseSchedulingError.self) {
            try DoseScheduler.schedule(firstDoseAt: referenceDose, intervalHours: 0, durationDays: 1, calendar: utcCalendar)
        }
        #expect(throws: DoseSchedulingError.self) {
            try DoseScheduler.schedule(firstDoseAt: referenceDose, intervalHours: 1, durationDays: 0, calendar: utcCalendar)
        }
        #expect(throws: DoseSchedulingError.self) {
            try DoseScheduler.schedule(firstDoseAt: referenceDose, intervalHours: Int.max, durationDays: 1, calendar: utcCalendar)
        }
    }
}
