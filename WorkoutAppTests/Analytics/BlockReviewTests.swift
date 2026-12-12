import Testing
import Foundation
import SwiftData
@testable import WorkoutApp

@MainActor
private func makeContext() throws -> ModelContext {
    let schema = Schema([
        Program.self, ProgramDay.self, DayExercise.self, WorkoutSession.self, SetLog.self,
        BodyWeightEntry.self, BodyMeasurementEntry.self, DailyCheckIn.self
    ])
    let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    return ModelContext(container)
}

@Suite("Block review", .serialized)
@MainActor
struct BlockReviewTests {
    private let start = Date(timeIntervalSince1970: 1_700_000_000)

    /// A 2-day program with a 3-week plan (week 3 is the deload).
    private func makeProgram(_ context: ModelContext, slot: UUID = UUID()) -> Program {
        let program = Program(name: "Test")
        program.plan = PeriodizationPlan(
            weeks: 3,
            deloadWeek: 3,
            targets: [slot.uuidString: (1...3).map { _ in PeriodizedTarget(sets: 3, reps: 5, rir: 2) }]
        )
        program.blockStartDate = start
        context.insert(program)
        for index in 0..<2 {
            let day = ProgramDay(name: "Day \(index)", sortIndex: index)
            day.program = program
            context.insert(day)
        }
        return program
    }

    /// One finished programmed session, `offset` days after the block start, with one squat set.
    @discardableResult
    private func addSession(_ context: ModelContext, program: Program, day offset: Int, weight: Double, reps: Int = 5, rir: Int = 2) -> WorkoutSession {
        let date = start.addingTimeInterval(Double(offset) * 86_400)
        let session = WorkoutSession(startDate: date, source: SessionSource.programmed, programUUID: program.uuid, programDayIndex: 0, programDayName: "Day")
        session.endDate = date.addingTimeInterval(3600)
        context.insert(session)
        let set = SetLog(exerciseName: "Back Squat", primaryMuscles: [], secondaryMuscles: [], weight: weight, reps: reps, rir: rir, timestamp: date)
        set.session = session
        context.insert(set)
        return session
    }

    private func allSessions(_ context: ModelContext) -> [WorkoutSession] {
        (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
    }

    @Test("summary reports strength gain, counts and leaves the deload out")
    func summaryShape() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        // 2 days per week x 3 weeks = 6 sessions; the last two are the deload.
        for (i, w) in [100.0, 100, 105, 110, 60, 60].enumerated() { addSession(context, program: program, day: i, weight: w) }
        try context.save()

        let summary = BlockSummaryBuilder.build(program: program, sessions: allSessions(context), blockNumber: 1, start: start, end: .distantFuture)
        #expect(summary.sessionsDone == 6)
        #expect(summary.sessionsPlanned == 6)
        #expect(summary.totalSets == 6)
        let squat = try #require(summary.lifts.first)
        #expect(squat.name == "Back Squat")
        #expect(squat.percent > 5)           // 100 -> 110, deload ignored
        #expect(!squat.isStalled)
        #expect(summary.improved.count == 1)
        #expect(summary.stalled.isEmpty)
    }

    @Test("a lift that did not move is flagged as stalled")
    func stalled() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        for (i, w) in [100.0, 100, 100, 100, 60, 60].enumerated() { addSession(context, program: program, day: i, weight: w) }
        try context.save()
        let summary = BlockSummaryBuilder.build(program: program, sessions: allSessions(context), blockNumber: 1, start: start, end: .distantFuture)
        #expect(summary.stalled.map(\.name) == ["Back Squat"])
    }

    @Test("a lift seen in only one working session has no comparison")
    func needsTwoSessions() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        addSession(context, program: program, day: 0, weight: 100)
        try context.save()
        let summary = BlockSummaryBuilder.build(program: program, sessions: allSessions(context), blockNumber: 1, start: start, end: .distantFuture)
        #expect(summary.lifts.isEmpty)
    }

    @Test("the review is pending once every week is done, and not before")
    func pendingWhenComplete() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        for i in 0..<5 { addSession(context, program: program, day: i, weight: 100) }
        #expect(BlockReviewState.pending(program: program, sessions: allSessions(context)) == nil)
        addSession(context, program: program, day: 5, weight: 100)
        let pending = try #require(BlockReviewState.pending(program: program, sessions: allSessions(context)))
        #expect(pending.blockNumber == 1)
    }

    @Test("skipping marks the block reviewed so the card goes away")
    func skipHides() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        for i in 0..<6 { addSession(context, program: program, day: i, weight: 100) }
        program.reviewedBlock = 1
        #expect(BlockReviewState.pending(program: program, sessions: allSessions(context)) == nil)
    }

    @Test("after the program rolls into a new block, the old one is still waiting for review")
    func previousBlockStillPending() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        for i in 0..<6 { addSession(context, program: program, day: i, weight: 100) }
        let rolled = start.addingTimeInterval(30 * 86_400)
        NextBlockPlanner.rollOver(program, now: rolled)
        #expect(program.blockNumber == 2)
        let pending = try #require(BlockReviewState.pending(program: program, sessions: allSessions(context)))
        #expect(pending.blockNumber == 1)
        #expect(pending.start == start)
        #expect(pending.end == rolled)

        program.reviewedBlock = 1
        #expect(BlockReviewState.pending(program: program, sessions: allSessions(context)) == nil)
    }

    @Test("repeating a block restarts at week 1 and marks the review done")
    func repeatBlock() throws {
        let context = try makeContext()
        let program = makeProgram(context)
        for i in 0..<6 { addSession(context, program: program, day: i, weight: 100) }
        NextBlockPlanner.repeatBlock(program, finishedBlock: 1, now: start.addingTimeInterval(40 * 86_400))
        #expect(program.blockNumber == 2)
        #expect(program.reviewedBlock == 1)
        let week = try #require(PeriodizationResolver.currentWeek(program: program, sessions: allSessions(context)))
        #expect(week.number == 1)
        #expect(!week.isBlockComplete)
    }

    @Test("the suggested rep style differs from the last one")
    func repStyleRotates() {
        for style in [RepProgression.staticReps, .linear, .reverseLinear, .undulating] {
            #expect(NextBlockPlanner.suggestedRepStyle(after: style) != style)
        }
    }

    @Test("generator inputs survive a save and load on the program")
    func inputsRoundTrip() throws {
        let context = try makeContext()
        let program = Program(name: "Gen")
        context.insert(program)
        var inputs = GeneratorInputs()
        inputs.goal = .strength
        inputs.daysPerWeek = 4
        inputs.gymType = .home
        inputs.homeGear = [.barbell, .landmine]
        inputs.priorities = [.chest: .more]
        program.generatorInputs = inputs
        #expect(program.generatorInputs == inputs)
    }

    @Test("the next block can be generated with new exercises and a new rep style")
    func nextBlockGeneration() throws {
        let context = try makeContext()
        var inputs = GeneratorInputs()
        inputs.name = "Plan"
        inputs.daysPerWeek = 3
        let generated = ProgramGenerator.generate(inputs)
        let first = ProgramGenerator.insert(generated, context: context, existingPrograms: [], inputs: inputs)
        #expect(first.generatorInputs != nil)
        let oldNames = Set(first.orderedDays.flatMap { $0.orderedExercises.map(\.name) })

        let second = try #require(NextBlockPlanner.generateNextBlock(
            from: first, finishedBlock: 1, freshExercises: true, repStyle: .linear,
            context: context, existingPrograms: [first]))
        #expect(second.blockNumber == 2)
        #expect(second.name.contains("Block 2"))
        #expect(second.isActive)
        #expect(!first.isActive)
        #expect(first.reviewedBlock == 1)
        #expect(second.generatorInputs?.repProgression == .linear)
        let newNames = Set(second.orderedDays.flatMap { $0.orderedExercises.map(\.name) })
        #expect(!newNames.isEmpty)
        #expect(newNames != oldNames)
    }
}
