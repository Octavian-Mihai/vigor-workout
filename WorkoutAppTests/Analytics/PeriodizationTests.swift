import Testing
import Foundation
import SwiftData
@testable import WorkoutApp

@Suite("Periodization")
struct PeriodizationTests {
    private func plan(slot: UUID, weeks: Int = 5, deload: Int? = 5) -> PeriodizationPlan {
        PeriodizationPlan(
            weeks: weeks,
            deloadWeek: deload,
            targets: [slot.uuidString: (1...weeks).map { PeriodizedTarget(sets: 3, reps: 6 + $0, rir: 2) }]
        )
    }

    @Test("a week is one pass through the rotation")
    func weekAdvancesPerRotation() {
        let p = plan(slot: UUID())
        #expect(PeriodizationResolver.currentWeek(plan: p, daysPerRotation: 3, completedProgrammedSessions: 0).number == 1)
        #expect(PeriodizationResolver.currentWeek(plan: p, daysPerRotation: 3, completedProgrammedSessions: 2).number == 1)
        #expect(PeriodizationResolver.currentWeek(plan: p, daysPerRotation: 3, completedProgrammedSessions: 3).number == 2)
        #expect(PeriodizationResolver.currentWeek(plan: p, daysPerRotation: 3, completedProgrammedSessions: 7).number == 3)
    }

    @Test("deload week is flagged and the block completes after the last week")
    func deloadAndCompletion() {
        let p = plan(slot: UUID())
        let deload = PeriodizationResolver.currentWeek(plan: p, daysPerRotation: 2, completedProgrammedSessions: 8)
        #expect(deload.number == 5)
        #expect(deload.isDeload)
        #expect(!deload.isBlockComplete)
        #expect(deload.label == "Deload week")

        let done = PeriodizationResolver.currentWeek(plan: p, daysPerRotation: 2, completedProgrammedSessions: 10)
        #expect(done.isBlockComplete)
        #expect(done.number == 5)
        #expect(!done.isDeload)
    }

    @Test("an empty rotation never divides by zero")
    func emptyRotation() {
        let w = PeriodizationResolver.currentWeek(plan: plan(slot: UUID()), daysPerRotation: 0, completedProgrammedSessions: 0)
        #expect(w.number == 1)
    }

    @Test("target lookup clamps the week and misses unknown slots")
    func targetLookup() {
        let slot = UUID()
        let p = plan(slot: slot)
        #expect(p.target(slot: slot, week: 1)?.reps == 7)
        #expect(p.target(slot: slot, week: 99)?.reps == 11)
        #expect(p.target(slot: UUID(), week: 1) == nil)
    }

    @Test("Program stores its plan as JSON and clears it")
    func programPlanRoundTrip() {
        let program = Program(name: "P")
        #expect(program.plan == nil)
        let p = plan(slot: UUID())
        program.plan = p
        #expect(program.plan == p)
        program.plan = nil
        #expect(program.periodizationJSON.isEmpty)
    }

    @Test("backup carries the plan and slot ids; old files without them still decode")
    @MainActor
    func backupRoundTrip() throws {
        let program = Program(name: "Gen")
        let day = ProgramDay(name: "A", sortIndex: 0)
        day.program = program
        let slot = UUID()
        let ex = DayExercise(name: "Back Squat", primaryMuscles: ["Quadriceps"], secondaryMuscles: [], targetSets: 3, targetReps: 7, sortIndex: 0)
        ex.slotID = slot
        ex.day = day
        program.days = [day]
        day.exercises = [ex]
        program.plan = plan(slot: slot)
        program.blockStartDate = Date(timeIntervalSince1970: 1_000_000)

        let file = ProgramTemplateService.make(from: program)
        let data = try ProgramTemplateService.encode(file)
        let decoded = try ProgramTemplateService.decode(data)
        #expect(decoded.program.periodization == program.plan)
        #expect(decoded.program.days[0].exercises[0].slotID == slot)

        let legacy = """
        {"version":1,"exportedAt":"2026-01-01T00:00:00Z","program":{"uuid":"11111111-1111-1111-1111-111111111111","name":"Old","isActive":false,"createdAt":"2026-01-01T00:00:00Z","days":[]}}
        """
        let old = try ProgramTemplateService.decode(Data(legacy.utf8))
        #expect(old.program.periodization == nil)
    }

    @Test("a program without a plan resolves no week and no target")
    func noPlanNoWeek() {
        let program = Program(name: "Plain")
        #expect(PeriodizationResolver.currentWeek(program: program, sessions: []) == nil)
    }
}

@Suite("Session draft seeding")
struct SessionDraftSeedingTests {
    @Test("a new set starts from the recommended reps and RIR, weight from last time")
    @MainActor
    func seedsFromTarget() {
        let controller = SessionController(program: nil, programDay: nil)
        let exercise = DraftExercise(
            name: "Back Squat", primaryMuscles: [], secondaryMuscles: [],
            targetSets: 3, targetReps: 4, targetRIR: 4
        )
        controller.exercises = [exercise]
        let previous = SetLog(exerciseName: "Back Squat", primaryMuscles: [], secondaryMuscles: [], weight: 100, reps: 8, rir: 3)

        controller.ensureDraft(for: exercise.id, unit: .kg, previousSets: [previous])
        let draft = controller.drafts[exercise.id]
        #expect(draft?.repsText == "4")
        #expect(draft?.rir == 4)
        #expect(draft?.weightText == WeightUnit.kg.formatNumber(100))
    }

    @Test("without a recommendation the previous session still seeds reps")
    @MainActor
    func fallsBackToPrevious() {
        let controller = SessionController(program: nil, programDay: nil)
        let exercise = DraftExercise(name: "Curl", primaryMuscles: [], secondaryMuscles: [])
        controller.exercises = [exercise]
        let previous = SetLog(exerciseName: "Curl", primaryMuscles: [], secondaryMuscles: [], weight: 20, reps: 10, rir: 2)
        controller.ensureDraft(for: exercise.id, unit: .kg, previousSets: [previous])
        #expect(controller.drafts[exercise.id]?.repsText == "10")
        #expect(controller.drafts[exercise.id]?.rir == 2)
    }
}
