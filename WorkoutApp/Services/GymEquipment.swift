import Foundation

/// Things a gym can have. Used to filter generated programs for a home gym.
/// A commercial gym is treated as having all of it.
enum GymEquipment: String, CaseIterable, Identifiable, Hashable, Codable {
    // Free weights
    case barbell, dumbbells, trapBar, kettlebell, landmine, sled
    // Racks, benches and bars
    case rack, bench, pullUpBar, backExtension, dipBars, abWheel, gluteHam, reverseHyper
    // Cables
    case cable
    // Machines
    case smith, latPulldown, rowMachine, legPress, hackSquat, legExtension, legCurl, calfMachine
    case chestPress, shoulderPress, pecDeck, assistedPullUp, absMachine, hipThrustMachine, armMachine, abductorMachine

    var id: String { rawValue }

    var title: String {
        switch self {
        case .barbell: return "Barbell and plates"
        case .dumbbells: return "Dumbbells"
        case .trapBar: return "Trap (hex) bar"
        case .kettlebell: return "Kettlebell"
        case .landmine: return "Landmine attachment"
        case .sled: return "Weight sled (push / pull)"
        case .abductorMachine: return "Abductor / adductor machine"
        case .reverseHyper: return "Reverse hyper"
        case .hipThrustMachine: return "Hip thrust machine"
        case .armMachine: return "Arm machine (preacher curl / triceps)"
        case .dipBars: return "Dip bars / parallel bars"
        case .abWheel: return "Ab wheel"
        case .gluteHam: return "Glute-ham developer"
        case .rack: return "Squat / power rack"
        case .bench: return "Adjustable bench"
        case .pullUpBar: return "Pull-up bar"
        case .backExtension: return "Back extension bench"
        case .cable: return "Cable tower / functional trainer / digital resistance"
        case .smith: return "Smith machine"
        case .latPulldown: return "Lat pulldown machine"
        case .rowMachine: return "Row machine (seated / T-bar)"
        case .legPress: return "Leg press"
        case .hackSquat: return "Hack squat / pendulum / belt squat"
        case .legExtension: return "Leg extension machine"
        case .legCurl: return "Leg curl machine"
        case .calfMachine: return "Calf raise machine"
        case .chestPress: return "Chest press machine"
        case .shoulderPress: return "Shoulder press machine"
        case .pecDeck: return "Pec deck / rear delt machine"
        case .assistedPullUp: return "Assisted pull-up / dip machine"
        case .absMachine: return "Ab crunch machine"
        }
    }

    enum Group: String, CaseIterable, Identifiable {
        case freeWeights = "Free weights"
        case racksAndBenches = "Racks, benches and bars"
        case cables = "Cables"
        case machines = "Machines"
        var id: String { rawValue }
    }

    var group: Group {
        switch self {
        case .barbell, .dumbbells, .trapBar, .kettlebell, .landmine, .sled: return .freeWeights
        case .rack, .bench, .pullUpBar, .backExtension, .dipBars, .abWheel, .gluteHam, .reverseHyper: return .racksAndBenches
        case .cable: return .cables
        default: return .machines
        }
    }

    static func items(in group: Group) -> [GymEquipment] {
        allCases.filter { $0.group == group }
    }

    /// A sensible starting point for a home gym: the basics most people own.
    static let homeDefault: Set<GymEquipment> = [.barbell, .dumbbells, .rack, .bench, .pullUpBar]

    /// What a catalog exercise needs. Anything not listed needs nothing (bodyweight).
    static func requirements(forExerciseID id: String) -> Set<GymEquipment> {
        requirementTable[id] ?? []
    }

    private static let requirementTable: [String: Set<GymEquipment>] = [
        "barbell-bench-press": [.barbell, .rack, .bench],
        "incline-barbell-bench-press": [.barbell, .rack, .bench],
        "incline-dumbbell-press": [.dumbbells, .bench],
        "dumbbell-bench-press": [.dumbbells, .bench],
        "machine-chest-press": [.chestPress],
        "smith-machine-bench-press": [.smith, .bench],
        "overhead-press": [.barbell, .rack],
        "dumbbell-shoulder-press": [.dumbbells],
        "machine-shoulder-press": [.shoulderPress],
        "landmine-press": [.barbell, .landmine],
        "lat-pulldown": [.latPulldown],
        "close-grip-lat-pulldown": [.latPulldown],
        "wide-grip-lat-pulldown": [.latPulldown],
        "pull-up": [.pullUpBar],
        "weighted-pull-up": [.pullUpBar],
        "chin-up": [.pullUpBar],
        "assisted-pull-up": [.assistedPullUp],
        "seated-cable-row": [.cable],
        "one-arm-cable-row": [.cable],
        "barbell-row": [.barbell],
        "chest-supported-dumbbell-row": [.dumbbells, .bench],
        "one-arm-dumbbell-row": [.dumbbells],
        "machine-row": [.rowMachine],
        "chest-supported-t-bar-row": [.rowMachine],
        "inverted-row": [.barbell, .rack],
        "back-squat": [.barbell, .rack],
        "front-squat": [.barbell, .rack],
        "box-squat": [.barbell, .rack],
        "leg-press": [.legPress],
        "hack-squat": [.hackSquat],
        "belt-squat": [.hackSquat],
        "pendulum-squat": [.hackSquat],
        "goblet-squat": [.dumbbells],
        "smith-machine-squat": [.smith],
        "romanian-deadlift": [.barbell],
        "deadlift": [.barbell],
        "sumo-deadlift": [.barbell],
        "trap-bar-deadlift": [.trapBar],
        "good-morning": [.barbell, .rack],
        "barbell-hip-thrust": [.barbell, .bench],
        "back-extension": [.backExtension],
        "single-leg-romanian-deadlift": [.dumbbells],
        "bulgarian-split-squat": [.dumbbells, .bench],
        "step-up": [.dumbbells, .bench],
        "walking-lunge": [.dumbbells],
        "reverse-lunge": [.dumbbells],
        "forward-lunge": [.dumbbells],
        "seated-leg-curl": [.legCurl],
        "lying-leg-curl": [.legCurl],
        "leg-extension": [.legExtension],
        "calf-raise": [.calfMachine],
        "lateral-raise": [.dumbbells],
        "cable-lateral-raise": [.cable],
        "reverse-pec-deck": [.pecDeck],
        "rear-delt-fly": [.dumbbells],
        "cable-rear-delt-fly": [.cable],
        "face-pull": [.cable],
        "dumbbell-curl": [.dumbbells],
        "hammer-curl": [.dumbbells],
        "incline-dumbbell-curl": [.dumbbells, .bench],
        "cable-curl": [.cable],
        "single-arm-cable-pushdown": [.cable],
        "overhead-dumbbell-triceps-extension": [.dumbbells],
        "incline-dumbbell-fly": [.dumbbells, .bench],
        "seated-calf-raise": [.calfMachine],
        "machine-lateral-raise": [.shoulderPress],
        "arnold-press": [.dumbbells, .bench],
        "sled-walk": [.sled],
        "reverse-sled-walk": [.sled],
        "bayesian-curl": [.cable],
        "barbell-curl": [.barbell],
        "preacher-curl": [.barbell, .bench],
        "tricep-pushdown": [.cable],
        "overhead-cable-triceps-extension": [.cable],
        "skull-crusher": [.barbell, .bench],
        "cable-fly": [.cable],
        "pec-deck": [.pecDeck],
        "dumbbell-fly": [.dumbbells, .bench],
        "cable-crunch": [.cable],
        "hanging-leg-raise": [.pullUpBar],
        "ab-crunch-machine": [.absMachine],
        "dips": [.dipBars],
        "kettlebell-swing": [.kettlebell],
        "landmine-row": [.barbell, .landmine],
        "landmine-squat": [.barbell, .landmine],
        "hip-thrust": [.hipThrustMachine],
        "machine-hip-abduction": [.abductorMachine],
        "machine-hip-adduction": [.abductorMachine],
        "reverse-hyper": [.reverseHyper],
        "preacher-curl-machine": [.armMachine],
        "ab-wheel": [.abWheel],
        "glute-ham-raise": [.gluteHam],
        "concentration-curl": [.dumbbells],
        "front-raise": [.dumbbells],
    ]
}
