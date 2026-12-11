import Foundation

/// What one exercise slot should look like in one week of a training block.
struct PeriodizedTarget: Codable, Equatable {
    var sets: Int
    var reps: Int
    /// Reps in reserve to aim for on working sets.
    var rir: Int
}

/// Week-by-week targets for a generated program. Stored on `Program` as JSON so the
/// SwiftData schema stays flat, and exported as an optional field so old files still load.
struct PeriodizationPlan: Codable, Equatable {
    /// Total weeks in the block, including a deload week if there is one.
    var weeks: Int
    /// 1-based week number of the deload, or nil when the block has none.
    var deloadWeek: Int?
    /// `DayExercise.slotID` (uuid string) -> one target per week, week 1 first.
    var targets: [String: [PeriodizedTarget]]

    func target(slot: UUID, week: Int) -> PeriodizedTarget? {
        guard let list = targets[slot.uuidString], !list.isEmpty else { return nil }
        let index = min(max(week, 1), list.count) - 1
        return list[index]
    }

    func isDeload(week: Int) -> Bool {
        deloadWeek == week
    }
}

/// Where the user is in the block: which week, and whether every week is done.
struct PeriodizationWeek: Equatable {
    let number: Int
    let total: Int
    let isDeload: Bool
    let isBlockComplete: Bool

    var label: String {
        isDeload ? "Deload week" : "Week \(number) of \(total)"
    }
}

enum PeriodizationResolver {
    /// A week is one pass through the program's rotation of days.
    static func currentWeek(
        plan: PeriodizationPlan,
        daysPerRotation: Int,
        completedProgrammedSessions: Int
    ) -> PeriodizationWeek {
        let perWeek = max(daysPerRotation, 1)
        let zeroBased = completedProgrammedSessions / perWeek
        let complete = zeroBased >= plan.weeks
        let number = min(zeroBased, plan.weeks - 1) + 1
        return PeriodizationWeek(
            number: max(number, 1),
            total: plan.weeks,
            isDeload: !complete && plan.isDeload(week: number),
            isBlockComplete: complete
        )
    }

    /// The week for a program, counting finished programmed sessions since the block started.
    static func currentWeek(program: Program, sessions: [WorkoutSession]) -> PeriodizationWeek? {
        guard let plan = program.plan else { return nil }
        let start = program.blockStartDate ?? .distantPast
        let done = sessions.filter {
            $0.isProgrammed
                && $0.endDate != nil
                && $0.programUUID == program.uuid
                && $0.startDate >= start
        }.count
        return currentWeek(plan: plan, daysPerRotation: program.orderedDays.count, completedProgrammedSessions: done)
    }

    /// This week's target for an exercise, or nil when the program has no plan for it
    /// (old programs, hand-built programs, exercises added after generation).
    static func target(for exercise: DayExercise, program: Program, week: PeriodizationWeek) -> PeriodizedTarget? {
        guard let plan = program.plan, let slot = exercise.slotID else { return nil }
        return plan.target(slot: slot, week: week.number)
    }
}
