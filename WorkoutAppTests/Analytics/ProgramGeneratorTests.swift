import Testing
import Foundation
import SwiftData
@testable import WorkoutApp

@Suite("ProgramGenerator")
struct ProgramGeneratorTests {
    private func inputs(
        days: Int = 3,
        minutes: Int = 60,
        goal: GeneratorGoal = .both,
        experience: GeneratorExperience = .intermediate,
        gear: Set<GymEquipment>? = nil
    ) -> GeneratorInputs {
        var i = GeneratorInputs()
        i.daysPerWeek = days
        i.minutesPerSession = minutes
        i.goal = goal
        i.experience = experience
        if let gear { i.gymType = .home; i.homeGear = gear }
        return i
    }

    @Test("auto split follows days per week")
    func autoSplit() {
        #expect(ProgramGenerator.dayKinds(split: .auto, days: 3) == [.fullBody, .fullBody, .fullBody])
        #expect(ProgramGenerator.dayKinds(split: .auto, days: 4) == [.upper, .lower, .upper, .lower])
        #expect(ProgramGenerator.dayKinds(split: .auto, days: 5).count == 5)
        #expect(ProgramGenerator.dayKinds(split: .auto, days: 6) == [.push, .pull, .legs, .push, .pull, .legs])
    }

    @Test("every day count produces non-empty days within the time budget")
    func daysAndBudget() {
        for days in 2...6 {
            for minutes in [20, 40, 60, 90, 120] {
                let g = ProgramGenerator.generate(inputs(days: days, minutes: minutes))
                #expect(g.days.count == days)
                for (day, mins) in zip(g.days, g.minutesPerDay) {
                    #expect(day.exercises.count >= 2, "days \(days) min \(minutes)")
                    // Trimming bottoms out at 2 exercises x 2 sets, so allow only that floor to exceed.
                    #expect(mins <= minutes || day.exercises.count <= 3, "days \(days) min \(minutes) got \(mins)")
                }
            }
        }
    }

    @Test("a longer session never has less work than a shorter one")
    func timeMonotonic() {
        let short = ProgramGenerator.generate(inputs(days: 3, minutes: 40))
        let long = ProgramGenerator.generate(inputs(days: 3, minutes: 90))
        let setsShort = short.days.flatMap(\.exercises).map(\.sets).reduce(0, +)
        let setsLong = long.days.flatMap(\.exercises).map(\.sets).reduce(0, +)
        #expect(setsLong > setsShort)
    }

    @Test("a home gym only gets exercises its gear can do; a commercial gym gets the full pool")
    func gearFilter() {
        let gear: Set<GymEquipment> = [.dumbbells, .bench]
        let g = ProgramGenerator.generate(inputs(days: 4, gear: gear))
        let all = g.days.flatMap(\.exercises)
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { GymEquipment.requirements(forExerciseID: $0.catalog.id).isSubset(of: gear) })

        let commercial = ProgramGenerator.generate(inputs(days: 4)).days.flatMap(\.exercises)
        #expect(commercial.contains { !GymEquipment.requirements(forExerciseID: $0.catalog.id).isSubset(of: gear) })
    }

    @Test("every split and day count builds usable, duplicate-free days")
    func allSplits() {
        for split in GeneratorSplit.allCases {
            for days in 2...6 {
                var i = inputs(days: days, minutes: 90)
                i.split = split
                let g = ProgramGenerator.generate(i)
                #expect(g.days.count == days)
                for day in g.days {
                    #expect(day.exercises.count >= 2, "\(split) \(days) \(day.name)")
                    let ids = day.exercises.map(\.catalog.id)
                    #expect(Set(ids).count == ids.count)
                }
            }
        }
    }

    @Test("body-part splits group the muscles the way they are named")
    func bodyPartGrouping() {
        #expect(ProgramGenerator.dayKinds(split: .chestBackArmsLegs, days: 3) == [.chestBack, .shouldersArms, .legs])
        #expect(ProgramGenerator.dayKinds(split: .bodyPart, days: 5) == [.chest, .back, .shoulders, .arms, .legs])
        var i = inputs(days: 3, minutes: 90)
        i.split = .chestBackArmsLegs
        let g = ProgramGenerator.generate(i)
        let arms = g.days[1].exercises.map(\.muscle)
        #expect(arms.contains(.biceps) && arms.contains(.triceps) && arms.contains(.lateralDelts))
    }

    @Test("an exercise is not repeated within a day")
    func noDuplicatesInDay() {
        for days in 2...6 {
            let g = ProgramGenerator.generate(inputs(days: days, minutes: 120))
            for day in g.days {
                let ids = day.exercises.map(\.catalog.id)
                #expect(Set(ids).count == ids.count, "\(day.name)")
            }
        }
    }

    @Test("repeated days use different exercises where the pool allows")
    func variety() {
        let g = ProgramGenerator.generate(inputs(days: 4, minutes: 90))
        let upperA = Set(g.days[0].exercises.map(\.catalog.id))
        let upperB = Set(g.days[2].exercises.map(\.catalog.id))
        #expect(upperA != upperB)
    }

    @Test("muscle priority changes sets and can drop isolation work")
    func priorities() {
        var base = inputs(days: 4, minutes: 120)
        let before = ProgramGenerator.generate(base).weeklySets[.biceps] ?? 0
        base.priorities = [.biceps: .more]
        let more = ProgramGenerator.generate(base).weeklySets[.biceps] ?? 0
        #expect(more > before)
        base.priorities = [.biceps: .less]
        let less = ProgramGenerator.generate(base)
        #expect(!less.days.flatMap(\.exercises).contains { $0.role == .isolation && $0.muscle == .biceps })
    }

    @Test("plan has one target per week per exercise, with a lighter deload last")
    func planShape() {
        var i = inputs(days: 3, experience: .intermediate)
        i.includeDeload = true
        let g = ProgramGenerator.generate(i)
        #expect(g.plan.weeks == 6)
        #expect(g.plan.deloadWeek == 6)
        for ex in g.days.flatMap(\.exercises) {
            let list = try! #require(g.plan.targets[ex.slotID.uuidString])
            #expect(list.count == 6)
            let work = list[0]
            let deload = list[5]
            #expect(deload.sets <= work.sets)
            #expect(deload.rir == 4)
        }
        i.includeDeload = false
        let none = ProgramGenerator.generate(i)
        #expect(none.plan.weeks == 5)
        #expect(none.plan.deloadWeek == nil)
    }

    @Test("rep styles move the right way across the block")
    func repStyles() {
        let linear = (0..<4).map { ProgramGenerator.reps(base: 6, week: $0, of: 4, style: .linear) }
        #expect(linear == linear.sorted(by: >))
        #expect(linear.first! > linear.last!)
        let reverse = (0..<4).map { ProgramGenerator.reps(base: 6, week: $0, of: 4, style: .reverseLinear) }
        #expect(reverse == reverse.sorted())
        #expect(reverse.last! > reverse.first!)
        let wave = (0..<4).map { ProgramGenerator.reps(base: 8, week: $0, of: 4, style: .undulating) }
        #expect(wave[0] < wave[1] && wave[2] < wave[3])
        let flat = (0..<4).map { ProgramGenerator.reps(base: 8, week: $0, of: 4, style: .staticReps) }
        #expect(Set(flat).count == 1)
    }

    @Test("RIR ramps toward failure, stays in range, and varied style cycles")
    func rirStyles() {
        let ramp = (0..<5).map { ProgramGenerator.rir(base: 2, week: $0, of: 5, style: .auto) }
        #expect(ramp.first! > ramp.last!)
        #expect(ramp.allSatisfy { (0...4).contains($0) })
        let varied = (0..<6).map { ProgramGenerator.rir(base: 2, week: $0, of: 6, style: .varied) }
        #expect(Set(varied).count > 1)
        #expect(ProgramGenerator.rir(base: 0, week: 5, of: 6, style: .auto) >= 0)
    }

    @Test("goal sets the rep range of the first compound")
    func goalReps() {
        let strength = ProgramGenerator.generate(inputs(goal: .strength))
        let hyper = ProgramGenerator.generate(inputs(goal: .hypertrophy))
        let s = strength.days[0].exercises.first { $0.role == .compound }!
        let h = hyper.days[0].exercises.first { $0.role == .compound }!
        #expect(s.reps < h.reps)
    }

    @Test("insert builds a Program whose exercises match the plan's week 1")
    @MainActor
    func insertProgram() throws {
        let schema = Schema([Program.self, ProgramDay.self, DayExercise.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let g = ProgramGenerator.generate(inputs(days: 3))
        let program = ProgramGenerator.insert(g, context: context, existingPrograms: [])

        #expect(program.isActive)
        #expect(program.plan == g.plan)
        #expect(program.blockStartDate != nil)
        #expect(program.orderedDays.count == 3)
        for day in program.orderedDays {
            for ex in day.orderedExercises {
                let slot = try #require(ex.slotID)
                let w1 = try #require(g.plan.target(slot: slot, week: 1))
                #expect(ex.targetSets == w1.sets)
                #expect(ex.targetReps == w1.reps)
            }
        }
        let week = try #require(PeriodizationResolver.currentWeek(program: program, sessions: []))
        #expect(week.number == 1)
    }
}

@Suite("Compound share recommendation")
struct CompoundShareTests {
    @Test("recommended share follows goal and experience")
    func recommended() {
        #expect(ProgramGenerator.recommendedCompoundShare(goal: .hypertrophy, experience: .beginner) == 0.85)
        #expect(ProgramGenerator.recommendedCompoundShare(goal: .strength, experience: .advanced) == 0.85)
        #expect(ProgramGenerator.recommendedCompoundShare(goal: .both, experience: .intermediate) == 0.65)
        #expect(ProgramGenerator.recommendedCompoundShare(goal: .hypertrophy, experience: .intermediate) == 0.55)
    }
}
