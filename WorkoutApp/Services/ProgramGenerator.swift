import Foundation
import SwiftData

// MARK: - Inputs

enum GeneratorGoal: String, CaseIterable, Identifiable, Codable {
    case hypertrophy, strength, both
    var id: String { rawValue }
}

enum GeneratorSplit: String, CaseIterable, Identifiable, Codable {
    case auto, fullBody, upperLower, upperLowerFull, pushPullLegs
    /// Chest & Back, Shoulders & Arms, Legs.
    case chestBackArmsLegs
    /// Chest, Back, Shoulders, Arms, Legs: one area per day.
    case bodyPart
    var id: String { rawValue }
}

enum GymType: String, CaseIterable, Identifiable, Codable {
    case commercial, home
    var id: String { rawValue }
}

enum GeneratorExperience: String, CaseIterable, Identifiable, Codable {
    case beginner, intermediate, advanced
    var id: String { rawValue }
}

enum RepProgression: String, CaseIterable, Identifiable, Codable {
    case auto, staticReps, linear, reverseLinear, undulating
    var id: String { rawValue }
}

enum RIRProgression: String, CaseIterable, Identifiable, Codable {
    /// Recommended: start easier and get closer to failure as the block goes on.
    case auto
    case staticRIR
    /// Cycle up and down from week to week.
    case varied
    var id: String { rawValue }
}

enum MusclePriority: Int, CaseIterable, Codable {
    case less = -1, normal = 0, more = 1
}

struct GeneratorInputs: Equatable, Codable {
    var name = "My Program"
    var goal: GeneratorGoal = .both
    var daysPerWeek = 3
    var split: GeneratorSplit = .auto
    /// Upper bound for one session.
    var minutesPerSession = 60
    var gymType: GymType = .commercial
    /// Only used for a home gym; a commercial gym is assumed to have everything.
    var homeGear: Set<GymEquipment> = GymEquipment.homeDefault
    var experience: GeneratorExperience = .beginner
    var priorities: [MuscleGroup: MusclePriority] = [:]
    var repProgression: RepProgression = .auto
    var rirProgression: RIRProgression = .auto
    var includeDeload = true
    var availableGear: Set<GymEquipment> {
        gymType == .commercial ? Set(GymEquipment.allCases) : homeGear
    }
    /// Advanced. nil = recommended (about 3).
    var setsPerExercise: Int? = nil
    /// Advanced. nil = recommended for goal and experience (see `recommendedCompoundShare`).
    /// 0.55 = 55% compound / 45% isolation, measured in working sets.
    var compoundShare: Double? = nil
    /// Advanced. nil = recommended for experience.
    var workingWeeks: Int? = nil
    /// Exercise ids to pick last, so the next block can bring in different movements. Not saved with the program.
    var avoidExerciseIDs: Set<String> = []
}

// MARK: - Output

enum SlotRole: String { case compound, isolation }

struct GeneratedExercise: Identifiable, Equatable {
    let slotID: UUID
    let catalog: CatalogExercise
    let role: SlotRole
    /// The muscle this slot exists to train; drives priorities and trimming.
    let muscle: MuscleGroup
    var sets: Int
    var reps: Int

    var id: UUID { slotID }
}

struct GeneratedDay: Equatable {
    var name: String
    var exercises: [GeneratedExercise]
}

struct GeneratedProgram {
    var name: String
    var days: [GeneratedDay]
    var plan: PeriodizationPlan
    var minutesPerDay: [Int]
    /// Hard sets per week by muscle (secondary muscles count half) at week 1.
    var weeklySets: [MuscleGroup: Double]
}

// MARK: - Generator

enum ProgramGenerator {
    // MARK: Pools of curated exercises (best first). Only catalog ids that exist and match equipment are used.

    enum Pool {
        case horizontalPush, verticalPush, verticalPull, horizontalPull
        case squat, hinge, lunge, kneeFlexion, kneeExtension, calves
        case lateralDelt, rearDelt, biceps, triceps, chestIsolation, core, hips

        var ids: [String] {
            switch self {
            case .horizontalPush:
                return ["barbell-bench-press", "incline-dumbbell-press", "machine-chest-press", "dumbbell-bench-press",
                        "incline-barbell-bench-press", "machine-press", "smith-machine-bench-press", "dips", "push-up"]
            case .verticalPush:
                return ["overhead-press", "dumbbell-shoulder-press", "machine-shoulder-press", "landmine-press"]
            case .verticalPull:
                return ["lat-pulldown", "pull-up", "close-grip-lat-pulldown", "wide-grip-lat-pulldown", "chin-up", "assisted-pull-up"]
            case .horizontalPull:
                return ["seated-cable-row", "barbell-row", "chest-supported-dumbbell-row", "one-arm-dumbbell-row",
                        "machine-row", "chest-supported-t-bar-row", "one-arm-cable-row", "landmine-row", "inverted-row"]
            case .squat:
                return ["back-squat", "leg-press", "hack-squat", "front-squat", "goblet-squat", "smith-machine-squat",
                        "belt-squat", "pendulum-squat", "box-squat", "landmine-squat"]
            case .hinge:
                return ["romanian-deadlift", "barbell-hip-thrust", "hip-thrust", "deadlift", "trap-bar-deadlift", "good-morning",
                        "back-extension", "glute-ham-raise", "reverse-hyper", "sumo-deadlift", "single-leg-romanian-deadlift", "kettlebell-swing"]
            case .lunge:
                return ["bulgarian-split-squat", "walking-lunge", "reverse-lunge", "step-up", "forward-lunge"]
            case .kneeFlexion:
                return ["seated-leg-curl", "lying-leg-curl", "glute-ham-raise", "nordic-curl"]
            case .kneeExtension:
                return ["leg-extension"]
            case .calves:
                return ["calf-raise"]
            case .lateralDelt:
                return ["lateral-raise", "cable-lateral-raise", "front-raise"]
            case .rearDelt:
                return ["reverse-pec-deck", "rear-delt-fly", "cable-rear-delt-fly", "face-pull"]
            case .biceps:
                return ["dumbbell-curl", "cable-curl", "barbell-curl", "hammer-curl", "incline-dumbbell-curl", "preacher-curl", "preacher-curl-machine", "concentration-curl"]
            case .triceps:
                return ["tricep-pushdown", "overhead-cable-triceps-extension", "skull-crusher"]
            case .chestIsolation:
                return ["cable-fly", "pec-deck", "dumbbell-fly"]
            case .hips:
                return ["machine-hip-abduction", "machine-hip-adduction"]
            case .core:
                return ["cable-crunch", "hanging-leg-raise", "ab-crunch-machine", "ab-wheel", "plank"]
            }
        }
    }

    struct Slot {
        let pool: Pool
        let role: SlotRole
        let muscle: MuscleGroup
    }

    enum DayKind: String {
        case fullBody = "Full Body", upper = "Upper", lower = "Lower", push = "Push", pull = "Pull", legs = "Legs"
        case chestBack = "Chest & Back", shouldersArms = "Shoulders & Arms"
        case chest = "Chest", back = "Back", shoulders = "Shoulders", arms = "Arms"
    }

    // MARK: Entry point

    static func generate(_ inputs: GeneratorInputs, catalog: [CatalogExercise] = ExerciseCatalog.all) -> GeneratedProgram {
        let days = min(max(inputs.daysPerWeek, 1), 7)
        let kinds = dayKinds(split: inputs.split, days: days)
        let byID = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })

        var usage: [String: Int] = [:]
        for id in inputs.avoidExerciseIDs { usage[id] = 1 }
        var occurrences: [DayKind: Int] = [:]
        var built: [GeneratedDay] = []

        for kind in kinds {
            let variant = occurrences[kind, default: 0]
            occurrences[kind] = variant + 1
            let repeats = kinds.filter { $0 == kind }.count
            let name = repeats > 1 ? "\(kind.rawValue) \(letter(variant))" : kind.rawValue

            var exercises: [GeneratedExercise] = []
            var usedToday = Set<String>()
            var compoundRank = 0
            for slot in template(kind, variant: variant) {
                let priority = inputs.priorities[slot.muscle] ?? .normal
                if slot.role == .isolation && priority == .less { continue }
                guard let pick = choose(slot.pool, byID: byID, inputs: inputs, usage: usage, usedToday: usedToday) else { continue }
                usage[pick.id, default: 0] += 1
                usedToday.insert(pick.id)

                let reps = baseReps(role: slot.role, compoundRank: compoundRank, goal: inputs.goal)
                if slot.role == .compound { compoundRank += 1 }
                exercises.append(GeneratedExercise(
                    slotID: UUID(),
                    catalog: pick,
                    role: slot.role,
                    muscle: slot.muscle,
                    sets: baseSets(role: slot.role, priority: priority, inputs: inputs),
                    reps: reps
                ))
            }
            exercises = applyCompoundShare(exercises, inputs: inputs)
            exercises = fitTime(exercises, inputs: inputs)
            built.append(GeneratedDay(name: name, exercises: exercises))
        }

        let plan = makePlan(days: built, inputs: inputs)
        var weekly: [MuscleGroup: Double] = [:]
        for day in built {
            for ex in day.exercises {
                for muscle in ex.catalog.primary { weekly[muscle, default: 0] += Double(ex.sets) }
                for muscle in ex.catalog.secondary { weekly[muscle, default: 0] += Double(ex.sets) * 0.5 }
            }
        }
        return GeneratedProgram(
            name: inputs.name,
            days: built,
            plan: plan,
            minutesPerDay: built.map { Int(estimatedMinutes($0.exercises).rounded()) },
            weeklySets: weekly
        )
    }

    // MARK: Split

    static func dayKinds(split: GeneratorSplit, days: Int) -> [DayKind] {
        switch split {
        case .fullBody:
            return Array(repeating: .fullBody, count: days)
        case .upperLower:
            return (0..<days).map { $0 % 2 == 0 ? .upper : .lower }
        case .upperLowerFull:
            let cycle: [DayKind] = [.upper, .lower, .fullBody]
            return (0..<days).map { cycle[$0 % cycle.count] }
        case .chestBackArmsLegs:
            let cycle: [DayKind] = [.chestBack, .shouldersArms, .legs]
            return (0..<days).map { cycle[$0 % cycle.count] }
        case .bodyPart:
            let cycle: [DayKind] = [.chest, .back, .shoulders, .arms, .legs]
            return (0..<days).map { cycle[$0 % cycle.count] }
        case .pushPullLegs:
            let cycle: [DayKind] = [.push, .pull, .legs]
            return (0..<days).map { cycle[$0 % cycle.count] }
        case .auto:
            switch days {
            case ...3: return Array(repeating: .fullBody, count: days)
            case 4: return [.upper, .lower, .upper, .lower]
            case 5: return [.upper, .lower, .push, .pull, .legs]
            default:
                let cycle: [DayKind] = [.push, .pull, .legs]
                return (0..<days).map { cycle[$0 % cycle.count] }
            }
        }
    }

    private static func letter(_ index: Int) -> String {
        String(UnicodeScalar(UInt8(65 + min(index, 25))))
    }

    /// Compounds first, then isolation. Alternate variants swap emphasis so repeated days differ.
    static func template(_ kind: DayKind, variant: Int) -> [Slot] {
        let odd = variant % 2 == 1
        func c(_ p: Pool, _ m: MuscleGroup) -> Slot { Slot(pool: p, role: .compound, muscle: m) }
        func i(_ p: Pool, _ m: MuscleGroup) -> Slot { Slot(pool: p, role: .isolation, muscle: m) }
        switch kind {
        case .fullBody:
            return odd
                ? [c(.hinge, .hamstrings), c(.verticalPull, .lats), c(.horizontalPush, .chest), c(.lunge, .quadriceps),
                   i(.kneeFlexion, .hamstrings), i(.lateralDelt, .lateralDelts), i(.triceps, .triceps), i(.calves, .calves), i(.core, .coreAndAbs)]
                : [c(.squat, .quadriceps), c(.horizontalPush, .chest), c(.horizontalPull, .lats), c(.verticalPush, .anteriorDelts),
                   i(.biceps, .biceps), i(.lateralDelt, .lateralDelts), i(.calves, .calves), i(.core, .coreAndAbs)]
        case .upper:
            return odd
                ? [c(.horizontalPull, .lats), c(.horizontalPush, .chest), c(.verticalPull, .lats), c(.verticalPush, .anteriorDelts),
                   i(.chestIsolation, .chest), i(.rearDelt, .posteriorDelts), i(.biceps, .biceps), i(.triceps, .triceps)]
                : [c(.horizontalPush, .chest), c(.horizontalPull, .lats), c(.verticalPush, .anteriorDelts), c(.verticalPull, .lats),
                   i(.lateralDelt, .lateralDelts), i(.triceps, .triceps), i(.biceps, .biceps), i(.rearDelt, .posteriorDelts)]
        case .lower:
            return odd
                ? [c(.hinge, .hamstrings), c(.squat, .quadriceps), i(.kneeExtension, .quadriceps), i(.kneeFlexion, .hamstrings),
                   i(.calves, .calves), i(.hips, .abductors), i(.core, .coreAndAbs)]
                : [c(.squat, .quadriceps), c(.hinge, .hamstrings), c(.lunge, .quadriceps), i(.kneeFlexion, .hamstrings),
                   i(.calves, .calves), i(.core, .coreAndAbs)]
        case .push:
            return [c(.horizontalPush, .chest), c(.verticalPush, .anteriorDelts), c(.horizontalPush, .chest),
                    i(.lateralDelt, .lateralDelts), i(.chestIsolation, .chest), i(.triceps, .triceps)]
        case .pull:
            return [c(.verticalPull, .lats), c(.horizontalPull, .lats), c(.horizontalPull, .lats),
                    i(.rearDelt, .posteriorDelts), i(.biceps, .biceps), i(.biceps, .biceps)]
        case .legs:
            return [c(.squat, .quadriceps), c(.hinge, .hamstrings), c(.lunge, .quadriceps),
                    i(.kneeFlexion, .hamstrings), i(.kneeExtension, .quadriceps), i(.calves, .calves), i(.hips, .adductors)]
        case .chestBack:
            return odd
                ? [c(.horizontalPull, .lats), c(.horizontalPush, .chest), c(.verticalPull, .lats), c(.horizontalPush, .chest),
                   i(.chestIsolation, .chest), i(.rearDelt, .posteriorDelts)]
                : [c(.horizontalPush, .chest), c(.horizontalPull, .lats), c(.horizontalPush, .chest), c(.verticalPull, .lats),
                   i(.chestIsolation, .chest), i(.rearDelt, .posteriorDelts)]
        case .shouldersArms:
            return odd
                ? [c(.verticalPush, .anteriorDelts), i(.triceps, .triceps), i(.biceps, .biceps), i(.lateralDelt, .lateralDelts),
                   i(.triceps, .triceps), i(.biceps, .biceps), i(.rearDelt, .posteriorDelts)]
                : [c(.verticalPush, .anteriorDelts), i(.lateralDelt, .lateralDelts), i(.biceps, .biceps), i(.triceps, .triceps),
                   i(.rearDelt, .posteriorDelts), i(.biceps, .biceps), i(.triceps, .triceps)]
        case .chest:
            return [c(.horizontalPush, .chest), c(.horizontalPush, .chest), c(.horizontalPush, .chest),
                    i(.chestIsolation, .chest), i(.chestIsolation, .chest), i(.triceps, .triceps)]
        case .back:
            return [c(.verticalPull, .lats), c(.horizontalPull, .lats), c(.horizontalPull, .lats), c(.verticalPull, .lats),
                    i(.rearDelt, .posteriorDelts), i(.biceps, .biceps)]
        case .shoulders:
            return [c(.verticalPush, .anteriorDelts), c(.verticalPush, .anteriorDelts),
                    i(.lateralDelt, .lateralDelts), i(.lateralDelt, .lateralDelts),
                    i(.rearDelt, .posteriorDelts), i(.rearDelt, .posteriorDelts)]
        case .arms:
            return [i(.biceps, .biceps), i(.triceps, .triceps), i(.biceps, .biceps), i(.triceps, .triceps),
                    i(.biceps, .biceps), i(.triceps, .triceps)]
        }
    }

    // MARK: Exercise choice

    /// Least-used first so repeated days get variety, then the pool's own order (best first).
    private static func choose(
        _ pool: Pool,
        byID: [String: CatalogExercise],
        inputs: GeneratorInputs,
        usage: [String: Int],
        usedToday: Set<String>
    ) -> CatalogExercise? {
        let candidates = pool.ids.enumerated().compactMap { offset, id -> (Int, Int, CatalogExercise)? in
            guard let ex = byID[id],
                  GymEquipment.requirements(forExerciseID: id).isSubset(of: inputs.availableGear),
                  !usedToday.contains(id) else { return nil }
            return (usage[id, default: 0], offset, ex)
        }
        return candidates.min { ($0.0, $0.1) < ($1.0, $1.1) }?.2
    }

    // MARK: Sets and reps

    static func baseReps(role: SlotRole, compoundRank: Int, goal: GeneratorGoal) -> Int {
        switch (goal, role) {
        case (.strength, .compound): return compoundRank == 0 ? 5 : 6
        case (.strength, .isolation): return 10
        case (.hypertrophy, .compound): return 8
        case (.hypertrophy, .isolation): return 12
        case (.both, .compound): return compoundRank == 0 ? 5 : 8
        case (.both, .isolation): return 12
        }
    }

    static func baseSets(role: SlotRole, priority: MusclePriority, inputs: GeneratorInputs) -> Int {
        var sets: Int
        if let custom = inputs.setsPerExercise {
            sets = custom
        } else {
            switch (role, inputs.experience) {
            case (.compound, .advanced): sets = 4
            case (.compound, _): sets = 3
            case (.isolation, .beginner): sets = 2
            case (.isolation, _): sets = 3
            }
        }
        sets += priority.rawValue
        return min(max(sets, 1), 6)
    }

    /// Share of working sets that should be compound lifts.
    /// Beginner 85%, strength 85%, general (both) 65%, hypertrophy 55%.
    static func recommendedCompoundShare(goal: GeneratorGoal, experience: GeneratorExperience) -> Double {
        if experience == .beginner { return 0.85 }
        switch goal {
        case .strength: return 0.85
        case .both: return 0.65
        case .hypertrophy: return 0.55
        }
    }

    static func resolvedCompoundShare(_ inputs: GeneratorInputs) -> Double {
        inputs.compoundShare ?? recommendedCompoundShare(goal: inputs.goal, experience: inputs.experience)
    }

    private static func applyCompoundShare(_ list: [GeneratedExercise], inputs: GeneratorInputs) -> [GeneratedExercise] {
        var out = list
        let share = resolvedCompoundShare(inputs)
        if share >= 0.80 {
            for index in out.indices where out[index].role == .compound { out[index].sets = min(out[index].sets + 1, 6) }
            if let last = out.lastIndex(where: { $0.role == .isolation }) { out.remove(at: last) }
        } else if share <= 0.50 {
            for index in out.indices where out[index].role == .isolation { out[index].sets = min(out[index].sets + 1, 6) }
        }
        return out
    }

    // MARK: Time

    static func restSeconds(role: SlotRole, reps: Int) -> Int {
        switch role {
        case .compound: return reps <= 6 ? 180 : 120
        case .isolation: return 75
        }
    }

    static func estimatedMinutes(_ exercises: [GeneratedExercise]) -> Double {
        exercises.reduce(0) { total, ex in
            let perSet = Double(40 + restSeconds(role: ex.role, reps: ex.reps)) / 60
            let warmup = ex.role == .compound ? 2.0 : 0
            return total + Double(ex.sets) * perSet + warmup + 0.5
        }
    }

    /// Trim the least important work first until the session fits the budget:
    /// isolation sets, then isolation exercises, then compound sets, then compounds.
    static func fitTime(_ list: [GeneratedExercise], inputs: GeneratorInputs) -> [GeneratedExercise] {
        var out = list
        let budget = Double(inputs.minutesPerSession)

        func rank(_ ex: GeneratedExercise) -> Int { (inputs.priorities[ex.muscle] ?? .normal).rawValue }
        /// Last matching exercise of the lowest-priority muscle.
        func pick(_ match: (GeneratedExercise) -> Bool) -> Int? {
            out.indices.filter { match(out[$0]) }.min { (rank(out[$0]), -$0) < (rank(out[$1]), -$1) }
        }

        while estimatedMinutes(out) > budget {
            if let i = pick({ $0.role == .isolation && $0.sets > 2 }) {
                out[i].sets -= 1
            } else if out.count > 3, let i = pick({ $0.role == .isolation }) {
                out.remove(at: i)
            } else if let i = pick({ $0.role == .compound && $0.sets > 2 }) {
                out[i].sets -= 1
            } else if out.count > 2, let i = pick({ _ in true }) {
                out.remove(at: i)
            } else {
                break
            }
        }
        return out
    }

    // MARK: Periodization

    static func workingWeeks(_ inputs: GeneratorInputs) -> Int {
        if let custom = inputs.workingWeeks { return min(max(custom, 2), 12) }
        switch inputs.experience {
        case .beginner: return 4
        case .intermediate: return 5
        case .advanced: return 6
        }
    }

    static func resolvedRepProgression(_ inputs: GeneratorInputs) -> RepProgression {
        guard inputs.repProgression == .auto else { return inputs.repProgression }
        switch inputs.goal {
        case .strength: return .linear
        case .hypertrophy: return .staticReps
        case .both: return .undulating
        }
    }

    static func baseRIR(role: SlotRole, experience: GeneratorExperience) -> Int {
        let base = role == .compound ? 2 : 1
        return min(base + (experience == .beginner ? 1 : 0), 4)
    }

    static func reps(base: Int, week: Int, of weeks: Int, style: RepProgression) -> Int {
        let t = weeks > 1 ? Double(week) / Double(weeks - 1) : 0
        switch style {
        case .auto, .staticReps:
            return base
        case .linear:
            return max(3, base + 2 - Int((2 * t).rounded()))
        case .reverseLinear:
            return base + Int((3 * t).rounded())
        case .undulating:
            return week % 2 == 0 ? max(3, base - 1) : base + 3
        }
    }

    static func rir(base: Int, week: Int, of weeks: Int, style: RIRProgression) -> Int {
        let value: Int
        switch style {
        case .staticRIR:
            value = base
        case .auto:
            let t = weeks > 1 ? Double(week) / Double(weeks - 1) : 1
            value = base + 1 - Int((2 * t).rounded())
        case .varied:
            value = base + [1, 0, 1, -1][week % 4]
        }
        return min(max(value, 0), 4)
    }

    static func makePlan(days: [GeneratedDay], inputs: GeneratorInputs) -> PeriodizationPlan {
        let working = workingWeeks(inputs)
        let total = working + (inputs.includeDeload ? 1 : 0)
        let repStyle = resolvedRepProgression(inputs)
        var targets: [String: [PeriodizedTarget]] = [:]

        for day in days {
            for ex in day.exercises {
                let baseRIRValue = baseRIR(role: ex.role, experience: inputs.experience)
                var weeks: [PeriodizedTarget] = []
                for week in 0..<working {
                    // Beginners hold volume steady; others add a set in the last two weeks of a long block.
                    let ramp = inputs.experience != .beginner && working >= 5 && week >= working - 2 && ex.sets < 4
                    weeks.append(PeriodizedTarget(
                        sets: ex.sets + (ramp ? 1 : 0),
                        reps: reps(base: ex.reps, week: week, of: working, style: repStyle),
                        rir: rir(base: baseRIRValue, week: week, of: working, style: inputs.rirProgression)
                    ))
                }
                if inputs.includeDeload {
                    weeks.append(PeriodizedTarget(sets: max(1, (ex.sets + 1) / 2), reps: ex.reps, rir: 4))
                }
                targets[ex.slotID.uuidString] = weeks
            }
        }
        return PeriodizationPlan(weeks: total, deloadWeek: inputs.includeDeload ? total : nil, targets: targets)
    }

    // MARK: Persist

    /// Turns a generated draft into a real `Program`. Week-1 targets become the day exercises' own targets.
    @MainActor
    @discardableResult
    static func insert(
        _ generated: GeneratedProgram,
        context: ModelContext,
        existingPrograms: [Program],
        makeActive: Bool = true,
        inputs: GeneratorInputs? = nil,
        blockNumber: Int = 1
    ) -> Program {
        if makeActive {
            for item in existingPrograms where item.isActive { item.isActive = false }
        }
        let names = Set(existingPrograms.map(\.name))
        var name = generated.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { name = "My Program" }
        if names.contains(name) {
            var n = 2
            while names.contains("\(name) \(n)") { n += 1 }
            name = "\(name) \(n)"
        }

        let program = Program(name: name, isActive: makeActive)
        program.plan = generated.plan
        program.blockStartDate = Date()
        program.blockNumber = blockNumber
        if var saved = inputs {
            saved.avoidExerciseIDs = []
            program.generatorInputs = saved
        }
        context.insert(program)

        for (dayIndex, day) in generated.days.enumerated() {
            let dayModel = ProgramDay(name: day.name, sortIndex: dayIndex)
            dayModel.program = program
            context.insert(dayModel)
            for (index, ex) in day.exercises.enumerated() {
                let week1 = generated.plan.target(slot: ex.slotID, week: 1)
                let model = DayExercise(
                    name: ex.catalog.name,
                    primaryMuscles: ex.catalog.primaryNames,
                    secondaryMuscles: ex.catalog.secondaryNames,
                    targetSets: week1?.sets ?? ex.sets,
                    targetReps: week1?.reps ?? ex.reps,
                    sortIndex: index,
                    equipment: ex.catalog.equipment
                )
                model.slotID = ex.slotID
                model.day = dayModel
                context.insert(model)
            }
        }
        try? context.save()
        return program
    }
}
