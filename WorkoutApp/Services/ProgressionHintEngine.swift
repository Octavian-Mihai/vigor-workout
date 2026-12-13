import Foundation

struct ProgressionSuggestion: Equatable {
    let weightKg: Double
    let reps: Int
    /// The plan's target reps in reserve for this exercise, when it has one.
    var rir: Int? = nil
}

/// A starting weight for a planned exercise, worked out from how last time actually went.
struct PlannedWeightSuggestion: Equatable {
    enum Direction: Equatable { case up, same, down }

    let weightKg: Double
    let direction: Direction
    /// Short line for the workout card, e.g. "Try 87.5 kg · up 2.5 from last time".
    let headline: String
    /// Why, in plain words, e.g. "Last time: 80 × 8 at RIR 4. For 4 reps at RIR 2 that is about 87.5 kg."
    let detail: String
}

enum ProgressionHintEngine {
    /// Heaviest change allowed from the last session's top weight, so one odd day can't swing the load.
    static let maxChange = 0.15

    /// Picks the weight for the first set of a planned exercise.
    ///
    /// Takes the best set from last time (weight, reps and how many reps were left in reserve), turns it
    /// into an estimated one-rep max, and asks what weight gives `targetReps` at `targetRIR`. So an easy
    /// set (high RIR) raises the weight, a grinder or missed reps lowers it, and a change in the target
    /// (fewer reps, deload week) moves it the right way. Rounded to a plate-friendly step.
    static func plannedWeight(
        previousSets: [SetLog],
        exerciseName: String,
        targetReps: Int,
        targetRIR: Int,
        unit: WeightUnit
    ) -> PlannedWeightSuggestion? {
        // Assisted lifts work backwards (less assistance is harder), so leave them to the old logic.
        guard targetReps > 0, !AssistedLoad.isAssisted(exerciseName) else { return nil }
        let usable = previousSets.filter { $0.weight > 0 && $0.reps > 0 }
        guard let best = usable.max(by: {
            OneRM.estimate(weight: $0.weight, reps: $0.reps, rir: $0.rir)
                < OneRM.estimate(weight: $1.weight, reps: $1.reps, rir: $1.rir)
        }) else { return nil }

        let oneRM = OneRM.estimate(weight: best.weight, reps: best.reps, rir: best.rir)
        var raw = oneRM / (1.0 + Double(targetReps + max(targetRIR, 0)) / 30.0)
        raw = min(max(raw, best.weight * (1 - maxChange)), best.weight * (1 + maxChange))

        let step = unit == .kg ? 2.5 : 5.0
        let rounded = max((unit.fromKg(raw) / step).rounded() * step, step)
        let weightKg = unit.toKg(rounded)
        let lastShown = unit.fromKg(best.weight)
        let delta = rounded - (lastShown / step).rounded() * step

        let direction: PlannedWeightSuggestion.Direction = delta > 0.001 ? .up : (delta < -0.001 ? .down : .same)
        let weightText = unit.formatNumber(weightKg)
        let lastText = "\(unit.formatNumber(best.weight)) × \(best.reps), RIR \(best.rir)"
        let deltaText = Formatters.trimmedNumber(abs(delta), decimals: 2)
        let headline: String
        let target = "\(weightText) \(unit.rawValue) × \(targetReps) @ RIR \(targetRIR)"
        switch direction {
        case .up: headline = "Try \(target) · up \(deltaText) from last time"
        case .down: headline = "Try \(target) · down \(deltaText) from last time"
        case .same: headline = "Try \(target) · same as last time"
        }
        let detail = "Last time: \(lastText). For \(targetReps) \(targetReps == 1 ? "rep" : "reps") at RIR \(targetRIR), that is about \(weightText) \(unit.rawValue)."
        return PlannedWeightSuggestion(weightKg: weightKg, direction: direction, headline: headline, detail: detail)
    }

    static func suggest(
        setIndex: Int,
        previousSessionSets: [SetLog],
        currentSessionSets: [DraftSet],
        targetReps: Int?,
        targetRIR: Int? = nil,
        unit: WeightUnit,
        lowerIsHarder: Bool = false
    ) -> ProgressionSuggestion? {
        guard var result = baseSuggestion(
            setIndex: setIndex,
            previousSessionSets: previousSessionSets,
            currentSessionSets: currentSessionSets,
            targetReps: targetReps,
            unit: unit,
            lowerIsHarder: lowerIsHarder
        ) else { return nil }
        result.rir = targetRIR
        return result
    }

    private static func baseSuggestion(
        setIndex: Int,
        previousSessionSets: [SetLog],
        currentSessionSets: [DraftSet],
        targetReps: Int?,
        unit: WeightUnit,
        lowerIsHarder: Bool
    ) -> ProgressionSuggestion? {
        let incrementKg = unit.toKg(unit == .kg ? 2.5 : 5.0)
        let resolvedTarget = targetReps
            ?? previousSessionSets[safe: setIndex]?.reps
            ?? currentSessionSets.last?.reps
            ?? 8

        let referenceSet: (weightKg: Double, reps: Int, rir: Int)? = {
            if setIndex < currentSessionSets.count {
                let set = currentSessionSets[setIndex]
                return (set.weightKg, set.reps, set.rir)
            }
            if let previous = previousSessionSets[safe: setIndex] {
                return (previous.weight, previous.reps, previous.rir)
            }
            if let last = currentSessionSets.last {
                return (last.weightKg, last.reps, last.rir)
            }
            if let last = previousSessionSets.last {
                return (last.weight, last.reps, last.rir)
            }
            return nil
        }()

        guard let reference = referenceSet else { return nil }

        let priorSets = currentSessionSets.prefix(setIndex)
        if !priorSets.isEmpty {
            let allHitTarget = priorSets.allSatisfy { $0.reps >= resolvedTarget && $0.rir <= 2 }
            let anyZeroRIR = priorSets.contains { $0.rir == 0 }
            let anyMissed = priorSets.contains { $0.reps < resolvedTarget }

            if anyZeroRIR {
                return ProgressionSuggestion(weightKg: reference.weightKg, reps: resolvedTarget)
            }
            if anyMissed {
                let eased = lowerIsHarder ? reference.weightKg + incrementKg : max(reference.weightKg - incrementKg, 0)
                return ProgressionSuggestion(
                    weightKg: eased > 0 ? eased : reference.weightKg,
                    reps: resolvedTarget
                )
            }
            if allHitTarget {
                let harder = lowerIsHarder ? max(reference.weightKg - incrementKg, 0) : reference.weightKg + incrementKg
                return ProgressionSuggestion(
                    weightKg: harder,
                    reps: resolvedTarget
                )
            }
        }

        return ProgressionSuggestion(weightKg: reference.weightKg, reps: resolvedTarget)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
