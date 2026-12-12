import Testing
import Foundation
import SwiftData
@testable import WorkoutApp

@Suite("Adaptive rest")
struct AdaptiveRestTests {
    @Test("a grinder rests longer than an easy set")
    func harderRestsLonger() {
        let hard = AdaptiveRest.seconds(base: 120, isCompound: true, reps: 8, rir: 0)
        let easy = AdaptiveRest.seconds(base: 120, isCompound: true, reps: 8, rir: 4)
        #expect(hard > 120)
        #expect(easy < 120)
    }

    @Test("a compound at RIR 0 rests longer than an isolation at RIR 3")
    func squatVsCurl() {
        let squat = AdaptiveRest.seconds(base: 180, isCompound: true, reps: 5, rir: 0)
        let curl = AdaptiveRest.seconds(base: 90, isCompound: false, reps: 12, rir: 3)
        #expect(squat > curl)
    }

    @Test("results are 15 s steps inside the limits")
    func clamped() {
        for rir in 0...5 {
            let s = AdaptiveRest.seconds(base: 400, isCompound: true, reps: 3, rir: rir)
            #expect(s % 15 == 0 && s >= AdaptiveRest.minimum && s <= AdaptiveRest.maximum)
        }
        #expect(AdaptiveRest.seconds(base: 20, isCompound: false, reps: 15, rir: 5) == AdaptiveRest.minimum)
    }
}

@Suite("Warm-up planner")
struct WarmupPlannerTests {
    @Test("first compound gets bar, 50, 70 and 85 percent, ascending and below the working weight")
    func fullRamp() {
        let plan = WarmupPlanner.plan(workingKg: 120, depth: .full, equipment: .barbell, unit: .kg, barKg: 20, barLb: 45)
        #expect(plan.count == 4)
        #expect(plan.first?.isBar == true)
        #expect(plan.map(\.weightKg) == plan.map(\.weightKg).sorted())
        #expect(plan.allSatisfy { $0.weightKg < 120 })
        #expect(plan.dropFirst().allSatisfy { $0.weightKg.truncatingRemainder(dividingBy: 2.5) == 0 })
    }

    @Test("a light working weight drops steps that collapse onto the bar")
    func lightWeight() {
        let plan = WarmupPlanner.plan(workingKg: 40, depth: .full, equipment: .barbell, unit: .kg, barKg: 20, barLb: 45)
        let weights = plan.map(\.weightKg)
        #expect(Set(weights).count == weights.count)
        #expect(plan.allSatisfy { $0.weightKg >= 20 && $0.weightKg < 40 })
    }

    @Test("dumbbell lifts get no empty-bar set")
    func noBar() {
        let plan = WarmupPlanner.plan(workingKg: 30, depth: .full, equipment: .dumbbell, unit: .kg)
        #expect(plan.allSatisfy { !$0.isBar })
    }

    @Test("depth: first lift is full, a later compound on warm muscles is one set, isolation gets none")
    func depthRules() {
        #expect(WarmupPlanner.depth(isFirstExercise: true, isCompound: true, equipment: .barbell, primaryMuscles: ["Quadriceps"], warmedMuscles: []) == .full)
        #expect(WarmupPlanner.depth(isFirstExercise: false, isCompound: true, equipment: .barbell, primaryMuscles: ["Quadriceps"], warmedMuscles: ["quadriceps"]) == .single)
        #expect(WarmupPlanner.depth(isFirstExercise: false, isCompound: true, equipment: .barbell, primaryMuscles: ["Lats"], warmedMuscles: ["quadriceps"]) == .short)
        #expect(WarmupPlanner.depth(isFirstExercise: false, isCompound: false, equipment: .dumbbell, primaryMuscles: ["Biceps"], warmedMuscles: []) == nil)
        #expect(WarmupPlanner.depth(isFirstExercise: true, isCompound: true, equipment: .bodyweight, primaryMuscles: ["Chest"], warmedMuscles: []) == nil)
    }
}

@Suite("PR gating and history", .serialized)
@MainActor
struct PRGatingTests {
    @Test("only 1 or 2 rep sets with enough history are celebrated")
    func gate() {
        #expect(PRDetector.qualifiesForCelebration(reps: 1, priorSessions: 2))
        #expect(PRDetector.qualifiesForCelebration(reps: 2, priorSessions: 5))
        #expect(!PRDetector.qualifiesForCelebration(reps: 3, priorSessions: 5))
        #expect(!PRDetector.qualifiesForCelebration(reps: 1, priorSessions: 1))
        #expect(!PRDetector.qualifiesForCelebration(reps: 8, priorSessions: 0))
    }

    private func context() throws -> ModelContext {
        let schema = Schema([Program.self, ProgramDay.self, DayExercise.self, WorkoutSession.self, SetLog.self,
                             BodyWeightEntry.self, BodyMeasurementEntry.self, DailyCheckIn.self])
        return ModelContext(try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]))
    }

    @Test("history skips the baseline sessions and lists later records newest first")
    func history() throws {
        let ctx = try context()
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        for (i, w) in [100.0, 100, 100, 105, 110].enumerated() {
            let date = start.addingTimeInterval(Double(i) * 86_400)
            let session = WorkoutSession(startDate: date, source: SessionSource.empty)
            session.endDate = date.addingTimeInterval(3600)
            ctx.insert(session)
            let set = SetLog(exerciseName: "Back Squat", primaryMuscles: [], secondaryMuscles: [], weight: w, reps: 5, rir: 2, timestamp: date)
            set.session = session
            ctx.insert(set)
        }
        let lifts = PRHistory.lifts(sessions: (try? ctx.fetch(FetchDescriptor<WorkoutSession>())) ?? [])
        let squat = try #require(lifts.first)
        #expect(squat.records.count == 2)           // 105 and 110; sessions 1 to 3 are baseline
        #expect(squat.best?.weightKg == 110)
        #expect(squat.records[0].date > squat.records[1].date)
    }

    @Test("a brand-new lifter gets no records")
    func noHistoryForNewLifter() throws {
        let ctx = try context()
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        for (i, w) in [100.0, 105].enumerated() {
            let date = start.addingTimeInterval(Double(i) * 86_400)
            let session = WorkoutSession(startDate: date, source: SessionSource.empty)
            session.endDate = date.addingTimeInterval(3600)
            ctx.insert(session)
            let set = SetLog(exerciseName: "Bench Press", primaryMuscles: [], secondaryMuscles: [], weight: w, reps: 5, rir: 2, timestamp: date)
            set.session = session
            ctx.insert(set)
        }
        #expect(PRHistory.lifts(sessions: (try? ctx.fetch(FetchDescriptor<WorkoutSession>())) ?? []).isEmpty)
    }
}

@Suite("Warm-up logging", .serialized)
@MainActor
struct WarmupLoggingTests {
    @Test("ticked warm-ups are saved on the session but are not sets")
    func savedApart() throws {
        let schema = Schema([Program.self, ProgramDay.self, DayExercise.self, WorkoutSession.self, SetLog.self,
                             BodyWeightEntry.self, BodyMeasurementEntry.self, DailyCheckIn.self])
        let ctx = ModelContext(try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]))
        let controller = SessionController(program: nil, programDay: nil)
        let exercise = DraftExercise(name: "Back Squat", primaryMuscles: ["Quadriceps", "Glutes"], secondaryMuscles: [])
        controller.exercises = [exercise]
        controller.toggleWarmup(exerciseID: exercise.id, set: WarmupSet(index: 0, weightKg: 20, reps: 8, fraction: nil, isBar: true))
        controller.toggleWarmup(exerciseID: exercise.id, set: WarmupSet(index: 1, weightKg: 60, reps: 5, fraction: 0.5, isBar: false))
        controller.toggleWarmup(exerciseID: exercise.id, set: WarmupSet(index: 1, weightKg: 60, reps: 5, fraction: 0.5, isBar: false)) // untick
        controller.logSet(exerciseID: exercise.id, weightKg: 100, reps: 5, rir: 2)

        let session = WorkoutSaver.save(controller: controller, context: ctx, durationSeconds: 600, endDate: Date())
        #expect(session.sets.count == 1)
        #expect(session.warmups.count == 1)
        #expect(session.warmups(for: "back squat").first?.weightKg == 20)
        #expect(WorkoutSummaryModel(session: session).totalSets == 1)
        #expect(StressCalculator.totalVolume(from: session.orderedSets) == 500)
    }
}
