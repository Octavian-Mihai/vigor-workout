import Foundation
import SwiftData

// MARK: - Summary

/// How one lift's estimated one-rep max moved across a training block.
struct LiftBlockChange: Identifiable, Equatable {
    let name: String
    let startOneRM: Double
    let endOneRM: Double
    let sets: Int

    var id: String { name }
    var percent: Double { startOneRM > 0 ? (endOneRM - startOneRM) / startOneRM * 100 : 0 }
    /// No real gain over the block (under 1%).
    var isStalled: Bool { percent < 1.0 }
}

struct BlockSummary: Equatable {
    let blockNumber: Int
    let weeks: Int
    let sessionsDone: Int
    let sessionsPlanned: Int
    let totalSets: Int
    let volumeKg: Double
    let lifts: [LiftBlockChange]

    var improved: [LiftBlockChange] { lifts.filter { !$0.isStalled }.sorted { $0.percent > $1.percent } }
    var stalled: [LiftBlockChange] { lifts.filter(\.isStalled).sorted { $0.percent < $1.percent } }
}

enum BlockSummaryBuilder {
    /// Summarises the programmed sessions of `program` that started in `start..<end`.
    /// Deload-week sessions count toward sets and volume but not toward strength change,
    /// because they are deliberately light.
    static func build(
        program: Program,
        sessions: [WorkoutSession],
        blockNumber: Int,
        start: Date,
        end: Date
    ) -> BlockSummary {
        let perWeek = max(program.orderedDays.count, 1)
        let weeks = program.plan?.weeks ?? 1
        let deloadWeek = program.plan?.deloadWeek

        let inBlock = sessions
            .filter {
                $0.isProgrammed && $0.endDate != nil && $0.programUUID == program.uuid
                    && $0.startDate >= start && $0.startDate < end
            }
            .sorted { $0.startDate < $1.startDate }

        var totalSets = 0
        var volume = 0.0
        // exercise key -> (display name, best e1RM per working session in order, set count)
        var perLift: [String: (name: String, bests: [Double], sets: Int)] = [:]
        var order: [String] = []

        for (index, session) in inBlock.enumerated() {
            let week = index / perWeek + 1
            let isDeload = deloadWeek == week
            var bestByLift: [String: Double] = [:]
            for set in session.sets {
                totalSets += 1
                volume += set.weight * Double(set.reps)
                let key = set.exerciseName.lowercased()
                if perLift[key] == nil {
                    perLift[key] = (set.exerciseName, [], 0)
                    order.append(key)
                }
                perLift[key]?.sets += 1
                guard !isDeload, set.weight > 0, set.reps > 0 else { continue }
                let e1rm = OneRM.estimate(exerciseName: set.exerciseName, weight: set.weight, reps: set.reps, rir: set.rir)
                bestByLift[key] = max(bestByLift[key] ?? 0, e1rm)
            }
            for (key, best) in bestByLift { perLift[key]?.bests.append(best) }
        }

        let lifts: [LiftBlockChange] = order.compactMap { key in
            guard let entry = perLift[key], entry.bests.count >= 2, let first = entry.bests.first else { return nil }
            // The last two working sessions, so one bad day doesn't decide the verdict.
            let end = entry.bests.suffix(2).max() ?? first
            return LiftBlockChange(name: entry.name, startOneRM: first, endOneRM: end, sets: entry.sets)
        }

        return BlockSummary(
            blockNumber: blockNumber,
            weeks: weeks,
            sessionsDone: inBlock.count,
            sessionsPlanned: weeks * perWeek,
            totalSets: totalSets,
            volumeKg: volume,
            lifts: lifts
        )
    }
}

// MARK: - When to show the review

struct PendingBlockReview: Equatable {
    let blockNumber: Int
    let start: Date
    let end: Date
}

enum BlockReviewState {
    /// The finished block that still needs its review, if any. Either the current block when every
    /// week is done, or the previous block once the program has already rolled into a new one.
    static func pending(program: Program, sessions: [WorkoutSession]) -> PendingBlockReview? {
        guard program.plan != nil else { return nil }
        if let week = PeriodizationResolver.currentWeek(program: program, sessions: sessions), week.isBlockComplete {
            guard program.reviewedBlock < program.blockNumber else { return nil }
            return PendingBlockReview(
                blockNumber: program.blockNumber,
                start: program.blockStartDate ?? .distantPast,
                end: .distantFuture
            )
        }
        if let previous = program.previousBlockStart,
           let current = program.blockStartDate,
           program.blockNumber > 1,
           program.reviewedBlock < program.blockNumber - 1 {
            return PendingBlockReview(blockNumber: program.blockNumber - 1, start: previous, end: current)
        }
        return nil
    }
}

// MARK: - Starting the next block

enum NextBlockPlanner {
    /// Starts the same plan over from week 1 on the same program.
    static func rollOver(_ program: Program, now: Date = Date()) {
        program.previousBlockStart = program.blockStartDate
        program.blockStartDate = now
        program.blockNumber += 1
    }

    /// Repeats the finished block as it is.
    static func repeatBlock(_ program: Program, finishedBlock: Int, now: Date = Date()) {
        if program.blockNumber == finishedBlock { rollOver(program, now: now) }
        program.reviewedBlock = max(program.reviewedBlock, finishedBlock)
    }

    /// A rep style different from the one just used, so the next block feels fresh.
    static func suggestedRepStyle(after current: RepProgression) -> RepProgression {
        let rotation: [RepProgression] = [.staticReps, .linear, .reverseLinear, .undulating]
        guard let index = rotation.firstIndex(of: current) else { return .linear }
        return rotation[(index + 1) % rotation.count]
    }

    static func baseName(_ name: String) -> String {
        guard let range = name.range(of: " · Block ") else { return name }
        return String(name[..<range.lowerBound])
    }

    /// Generates a new program for the next block from the settings the old one came from.
    /// `freshExercises` steers the pick toward movements the finished block did not use.
    @MainActor
    @discardableResult
    static func generateNextBlock(
        from program: Program,
        finishedBlock: Int,
        freshExercises: Bool,
        repStyle: RepProgression,
        context: ModelContext,
        existingPrograms: [Program]
    ) -> Program? {
        guard var inputs = program.generatorInputs else { return nil }
        inputs.repProgression = repStyle
        let next = finishedBlock + 1
        inputs.name = "\(baseName(program.name)) · Block \(next)"
        if freshExercises {
            let names = Set(program.orderedDays.flatMap { $0.orderedExercises.map { $0.name.lowercased() } })
            inputs.avoidExerciseIDs = Set(ExerciseCatalog.all.filter { names.contains($0.name.lowercased()) }.map(\.id))
        }
        let generated = ProgramGenerator.generate(inputs)
        let created = ProgramGenerator.insert(
            generated,
            context: context,
            existingPrograms: existingPrograms,
            inputs: inputs,
            blockNumber: next
        )
        program.reviewedBlock = max(program.reviewedBlock, finishedBlock)
        return created
    }
}
