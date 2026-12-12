import Foundation

struct WarmupSet: Identifiable, Equatable {
    var id: Int { index }
    let index: Int
    let weightKg: Double
    let reps: Int
    /// Share of the working weight, nil for the empty bar.
    let fraction: Double?
    let isBar: Bool
}

enum WarmupDepth: Equatable {
    /// Bar, 50%, 70%, 85%: for the first lift of the day.
    case full
    /// 60% and 80%: a compound that works muscles not warmed up yet.
    case short
    /// One set at about 70%: the muscles are already warm, or it's a lighter first lift.
    case single
}

enum WarmupPlanner {
    /// How much warm-up an exercise needs, or nil for none (small isolation lifts after the first,
    /// bodyweight work).
    static func depth(
        isFirstExercise: Bool,
        isCompound: Bool,
        equipment: ExerciseEquipment,
        primaryMuscles: [String],
        warmedMuscles: Set<String>
    ) -> WarmupDepth? {
        guard equipment != .bodyweight else { return nil }
        if isFirstExercise { return isCompound ? .full : .single }
        guard isCompound else { return nil }
        let overlap = primaryMuscles.contains { warmedMuscles.contains($0.lowercased()) }
        return overlap ? .single : .short
    }

    /// Warm-up sets for a working weight, rounded to loadable weights (bar plus plates for barbells).
    static func plan(
        workingKg: Double,
        depth: WarmupDepth,
        equipment: ExerciseEquipment,
        unit: WeightUnit,
        barKg: Double = 0,
        barLb: Double = 0
    ) -> [WarmupSet] {
        guard workingKg > 0 else { return [] }
        let step = unit == .kg ? 2.5 : 5.0
        let working = unit.fromKg(workingKg)
        let bar = EquipmentSettings.plateBaseWeight(for: equipment, unit: unit, barKg: barKg, barLb: barLb)
        let hasBar = equipment == .barbell && bar > 0

        var ramp: [(fraction: Double?, reps: Int)]
        switch depth {
        case .full: ramp = [(nil, 8), (0.5, 5), (0.7, 3), (0.85, 1)]
        case .short: ramp = [(0.6, 5), (0.8, 2)]
        case .single: ramp = [(0.7, 3)]
        }
        if !hasBar { ramp.removeAll { $0.fraction == nil } }

        var result: [WarmupSet] = []
        var lastShown = 0.0
        for item in ramp {
            var shown: Double
            if let fraction = item.fraction {
                shown = (working * fraction / step).rounded() * step
                if hasBar { shown = max(shown, bar) }
            } else {
                shown = bar
            }
            // Skip steps that collapse onto the previous one or reach the working weight.
            guard shown > lastShown + 0.001, shown < working - 0.001, shown > 0 else { continue }
            lastShown = shown
            result.append(WarmupSet(
                index: result.count,
                weightKg: unit.toKg(shown),
                reps: item.reps,
                fraction: item.fraction,
                isBar: item.fraction == nil
            ))
        }
        return result
    }
}
