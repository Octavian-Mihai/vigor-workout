import Foundation

/// Rest length that follows how hard the set was: a grinder on a big lift earns a long rest,
/// an easy set on a small lift needs little.
enum AdaptiveRest {
    static let minimum = 45
    static let maximum = 300

    /// - Parameters:
    ///   - base: the exercise's normal rest (its own setting, or the compound/isolation default).
    ///   - reps: reps just logged; heavy low-rep sets rest longer on compounds.
    ///   - rir: reps left in reserve on the set just logged.
    static func seconds(base: Int, isCompound: Bool, reps: Int, rir: Int) -> Int {
        let rirFactor: Double
        switch rir {
        case ..<1: rirFactor = 1.3
        case 1: rirFactor = 1.15
        case 2: rirFactor = 1.0
        case 3: rirFactor = 0.9
        default: rirFactor = 0.8
        }
        let repFactor = (isCompound && reps > 0 && reps <= 5) ? 1.1 : 1.0
        let raw = Double(base) * rirFactor * repFactor
        let stepped = Int((raw / 15).rounded()) * 15
        return min(max(stepped, minimum), maximum)
    }

    /// Big lifts work more than one muscle group.
    static func isCompound(primaryMuscles: [String], equipment: ExerciseEquipment) -> Bool {
        primaryMuscles.count >= 2 || (equipment == .barbell && !primaryMuscles.isEmpty)
    }
}
