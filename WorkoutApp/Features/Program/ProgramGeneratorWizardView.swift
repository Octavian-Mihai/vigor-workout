import SwiftUI
import SwiftData

/// "Smart Generation": a short questionnaire, then a generated, periodized program.
/// Every question has a recommended default, so tapping Next all the way through works.
struct ProgramGeneratorWizardView: View {
    var onCreated: (Program) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Program.createdAt) private var programs: [Program]

    @State private var inputs = GeneratorInputs()
    @State private var step: WizardStep = .goal
    @State private var wantsAdvanced = false
    @State private var generated: GeneratedProgram?
    @State private var completedChecks = 0

    @AppStorage("generatorEquipment") private var savedEquipment = ""

    enum WizardStep: Int, CaseIterable {
        case goal, days, split, time, equipment, experience, focus, advancedGate, advanced, name, generate

        var title: String {
            switch self {
            case .goal: return "What is your primary goal?"
            case .days: return "How many times per week would you like to train?"
            case .split: return "How do you prefer to structure your training?"
            case .time: return "How much time would you like to budget per session?"
            case .equipment: return "Which equipment do you have?"
            case .experience: return "What is your lifting experience?"
            case .focus: return "Which muscles should get more or less focus?"
            case .advancedGate: return "Would you like to customize advanced options?"
            case .advanced: return "Advanced options"
            case .name: return "What would you like to name this program?"
            case .generate: return "Generating your program"
            }
        }
    }

    private static let generationChecks = [
        "Experience", "Muscle prioritization", "Equipment availability", "Exercise selection",
        "Strength and size focus", "Time efficiency", "Periodization", "Deload planning",
    ]

    private var visibleSteps: [WizardStep] {
        WizardStep.allCases.filter { wantsAdvanced || $0 != .advanced }
    }

    private var progress: Double {
        let steps = visibleSteps
        guard let index = steps.firstIndex(of: step) else { return 0 }
        return Double(index + 1) / Double(steps.count)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: progress)
                    .padding(.horizontal)
                    .accessibilityLabel("Progress")

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(step.title)
                            .font(.title2.weight(.bold))
                            .accessibilityAddTraits(.isHeader)
                        content
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if step != .generate || generated != nil {
                    Button(action: next) {
                        Text(step == .generate ? "Create program" : "Next")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canAdvance)
                    .padding()
                }
            }
            .navigationTitle("Create Program")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if step == .goal {
                        Button("Cancel") { dismiss() }
                    } else {
                        Button { back() } label: { Label("Back", systemImage: "chevron.left") }
                    }
                }
            }
            .onAppear(perform: restoreEquipment)
        }
        .interactiveDismissDisabled(step != .goal)
    }

    // MARK: Steps

    @ViewBuilder
    private var content: some View {
        switch step {
        case .goal:
            ForEach(GeneratorGoal.allCases) { goal in
                OptionCard(title: goal.title, subtitle: goal.blurb, selected: inputs.goal == goal) { inputs.goal = goal }
            }
        case .days:
            daysStepper
        case .split:
            ForEach(GeneratorSplit.allCases) { split in
                OptionCard(title: split.title, subtitle: split.blurb, selected: inputs.split == split) { inputs.split = split }
            }
        case .time:
            ForEach([20, 40, 60, 90, 120], id: \.self) { minutes in
                OptionCard(title: "Up to \(minutes) minutes", subtitle: nil, selected: inputs.minutesPerSession == minutes) {
                    inputs.minutesPerSession = minutes
                }
            }
        case .equipment:
            equipmentList
        case .experience:
            ForEach(GeneratorExperience.allCases) { level in
                OptionCard(title: level.title, subtitle: level.blurb, selected: inputs.experience == level) { inputs.experience = level }
            }
        case .focus:
            focusList
        case .advancedGate:
            OptionCard(title: "No, continue with defaults", subtitle: nil, selected: !wantsAdvanced) { wantsAdvanced = false }
            OptionCard(
                title: "Yes, customize advanced options",
                subtitle: "Sets per exercise, compound vs. isolation balance, rep and RIR progression, deload and block length.",
                selected: wantsAdvanced
            ) { wantsAdvanced = true }
        case .advanced:
            advancedForm
        case .name:
            TextField("Name", text: $inputs.name)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
        case .generate:
            generateContent
        }
    }

    private var daysStepper: some View {
        VStack(spacing: 8) {
            HStack(spacing: 24) {
                Button { inputs.daysPerWeek = max(2, inputs.daysPerWeek - 1) } label: {
                    Image(systemName: "minus").frame(width: 44, height: 44)
                }
                .buttonStyle(.bordered).clipShape(Circle())
                .accessibilityLabel("Fewer days")
                Text("\(inputs.daysPerWeek)").font(.system(size: 48, weight: .bold)).monospacedDigit()
                Button { inputs.daysPerWeek = min(6, inputs.daysPerWeek + 1) } label: {
                    Image(systemName: "plus").frame(width: 44, height: 44)
                }
                .buttonStyle(.bordered).clipShape(Circle())
                .accessibilityLabel("More days")
            }
            Text("times per week").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private static let equipmentChoices: [ExerciseEquipment] = [.barbell, .dumbbell, .machine, .kettlebell, .bodyweight]

    private var equipmentList: some View {
        VStack(spacing: 8) {
            ForEach(Self.equipmentChoices) { item in
                let isOn = inputs.equipment.contains(item)
                OptionCard(title: item.displayTitle, subtitle: nil, selected: isOn, multi: true) {
                    if isOn { inputs.equipment.remove(item) } else { inputs.equipment.insert(item) }
                }
            }
            if inputs.equipment.isEmpty {
                Text("Pick at least one.").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private static let focusMuscles: [MuscleGroup] = [
        .chest, .lats, .lateralDelts, .posteriorDelts, .biceps, .triceps, .coreAndAbs,
        .quadriceps, .hamstrings, .glutes, .calves,
    ]

    private var focusList: some View {
        VStack(spacing: 0) {
            ForEach(Self.focusMuscles) { muscle in
                let current = inputs.priorities[muscle] ?? .normal
                HStack {
                    Text(muscle.rawValue)
                    Spacer()
                    priorityButton(muscle, .less, current: current, icon: "hand.thumbsdown.fill", label: "Less focus")
                    priorityButton(muscle, .more, current: current, icon: "hand.thumbsup.fill", label: "More focus")
                }
                .frame(minHeight: 52)
                Divider()
            }
        }
    }

    private func priorityButton(_ muscle: MuscleGroup, _ value: MusclePriority, current: MusclePriority, icon: String, label: String) -> some View {
        Button {
            inputs.priorities[muscle] = current == value ? nil : value
        } label: {
            Image(systemName: icon)
                .frame(width: 44, height: 44)
                .background(current == value ? Color.accentColor : Color.secondary.opacity(0.2), in: Circle())
                .foregroundStyle(current == value ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label): \(muscle.rawValue)")
        .accessibilityAddTraits(current == value ? .isSelected : [])
    }

    private var advancedForm: some View {
        VStack(alignment: .leading, spacing: 20) {
            Stepper(
                value: Binding(get: { inputs.setsPerExercise ?? 3 }, set: { inputs.setsPerExercise = $0 }),
                in: 2...6
            ) {
                VStack(alignment: .leading) {
                    Text("Sets per exercise")
                    Text(inputs.setsPerExercise.map { "\($0) sets" } ?? "Recommended (about 3)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if inputs.setsPerExercise != nil {
                Button("Use recommended sets") { inputs.setsPerExercise = nil }.font(.footnote)
            }

            VStack(alignment: .leading) {
                Text("\(Int((inputs.compoundShare * 100).rounded()))% compound | \(Int(((1 - inputs.compoundShare) * 100).rounded()))% isolation")
                Slider(value: $inputs.compoundShare, in: 0.25...0.75, step: 0.05)
                    .accessibilityLabel("Compound versus isolation balance")
                HStack {
                    Text("More isolation"); Spacer(); Text("More compound")
                }.font(.caption).foregroundStyle(.secondary)
            }

            Picker("Rep ranges each week", selection: $inputs.repProgression) {
                ForEach(RepProgression.allCases) { Text($0.title).tag($0) }
            }
            Text(inputs.repProgression.blurb).font(.caption).foregroundStyle(.secondary)

            Picker("RIR targets each week", selection: $inputs.rirProgression) {
                ForEach(RIRProgression.allCases) { Text($0.title).tag($0) }
            }
            Text(inputs.rirProgression.blurb).font(.caption).foregroundStyle(.secondary)

            Toggle(isOn: $inputs.includeDeload) {
                VStack(alignment: .leading) {
                    Text("Deload week")
                    Text("The block ends with a lighter week to recover.").font(.caption).foregroundStyle(.secondary)
                }
            }

            Stepper(
                value: Binding(get: { inputs.workingWeeks ?? ProgramGenerator.workingWeeks(inputs) }, set: { inputs.workingWeeks = $0 }),
                in: 3...8
            ) {
                VStack(alignment: .leading) {
                    Text("Training weeks before the deload")
                    Text("\(inputs.workingWeeks ?? ProgramGenerator.workingWeeks(inputs)) weeks")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var generateContent: some View {
        if let generated {
            preview(generated)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(Self.generationChecks.enumerated()), id: \.offset) { index, label in
                    HStack {
                        Text(label)
                        Spacer()
                        if index < completedChecks {
                            Image(systemName: "checkmark.circle.fill")
                        } else if index == completedChecks {
                            ProgressView()
                        }
                    }
                    .frame(minHeight: 44)
                    Divider()
                }
            }
            .task { await runGeneration() }
        }
    }

    private func preview(_ generated: GeneratedProgram) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(generated.days.enumerated()), id: \.offset) { index, day in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(day.name).font(.headline)
                        Spacer()
                        Text("~\(generated.minutesPerDay[index]) min").font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(day.exercises) { ex in
                        HStack {
                            Text(ex.catalog.name).font(.subheadline)
                            Spacer()
                            Text("\(ex.sets) × \(ex.reps)").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            }
            weeksTable(generated)
            Text("You can edit any day after it's created.").font(.footnote).foregroundStyle(.secondary)
        }
    }

    /// Shows the first compound lift of the first day so the week-to-week shape is visible.
    private func weeksTable(_ generated: GeneratedProgram) -> some View {
        let sample = generated.days.first?.exercises.first
        return VStack(alignment: .leading, spacing: 6) {
            Text("Week by week").font(.headline)
            if let sample {
                Text(sample.catalog.name).font(.caption).foregroundStyle(.secondary)
                ForEach(1...generated.plan.weeks, id: \.self) { week in
                    if let t = generated.plan.target(slot: sample.slotID, week: week) {
                        HStack {
                            Text(generated.plan.isDeload(week: week) ? "Deload" : "Week \(week)")
                            Spacer()
                            Text("\(t.sets) × \(t.reps) · RIR \(t.rir)").foregroundStyle(.secondary).monospacedDigit()
                        }
                        .font(.subheadline)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: Actions

    private var canAdvance: Bool {
        switch step {
        case .equipment: return !inputs.equipment.isEmpty
        case .name: return !inputs.name.trimmingCharacters(in: .whitespaces).isEmpty
        case .generate: return generated != nil
        default: return true
        }
    }

    private func next() {
        if step == .generate {
            guard let generated else { return }
            let program = ProgramGenerator.insert(generated, context: modelContext, existingPrograms: programs)
            persistEquipment()
            dismiss()
            onCreated(program)
            return
        }
        let steps = visibleSteps
        guard let index = steps.firstIndex(of: step), index + 1 < steps.count else { return }
        let target = steps[index + 1]
        if target == .generate {
            generated = nil
            completedChecks = 0
        } else if target == .name, inputs.name == GeneratorInputs().name {
            inputs.name = suggestedName()
        }
        step = target
    }

    private func back() {
        let steps = visibleSteps
        guard let index = steps.firstIndex(of: step), index > 0 else { return }
        generated = nil
        step = steps[index - 1]
    }

    private func runGeneration() async {
        for _ in Self.generationChecks {
            try? await Task.sleep(for: .milliseconds(220))
            completedChecks += 1
        }
        generated = ProgramGenerator.generate(inputs)
    }

    private func suggestedName() -> String {
        let kinds = ProgramGenerator.dayKinds(split: inputs.split, days: inputs.daysPerWeek)
        let base = Set(kinds).count == 1 ? kinds[0].rawValue : "\(inputs.daysPerWeek)-Day"
        let names = Set(programs.map(\.name))
        guard names.contains(base) else { return base }
        var n = 2
        while names.contains("\(base) \(n)") { n += 1 }
        return "\(base) \(n)"
    }

    private func restoreEquipment() {
        let raws = savedEquipment.split(separator: ",").map(String.init)
        let items = raws.compactMap { ExerciseEquipment(rawValue: $0) }
        if !items.isEmpty { inputs.equipment = Set(items) }
        else { inputs.equipment = Set(Self.equipmentChoices) }
    }

    private func persistEquipment() {
        savedEquipment = inputs.equipment.map(\.rawValue).sorted().joined(separator: ",")
    }
}

// MARK: - Option card

private struct OptionCard: View {
    let title: String
    let subtitle: String?
    let selected: Bool
    var multi = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.body.weight(.semibold)).foregroundStyle(.primary)
                    if let subtitle {
                        Text(subtitle).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: selected ? (multi ? "checkmark.square.fill" : "largecircle.fill.circle") : (multi ? "square" : "circle"))
                    .font(.title3)
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Copy

extension GeneratorGoal {
    var title: String {
        switch self {
        case .hypertrophy: return "Muscle hypertrophy"
        case .strength: return "Muscle strength"
        case .both: return "Both strength & hypertrophy"
        }
    }
    var blurb: String {
        switch self {
        case .hypertrophy: return "Focus on muscle size using moderate weights and reps."
        case .strength: return "Focus on maximal strength using heavier weights for fewer reps."
        case .both: return "Balance strength and size with a variety of weight and rep schemes."
        }
    }
}

extension GeneratorSplit {
    var title: String {
        switch self {
        case .auto: return "No preference"
        case .fullBody: return "Full body"
        case .upperLowerFull: return "Upper / Lower / Full body"
        case .pushPullLegs: return "Push / Pull / Legs"
        }
    }
    var blurb: String {
        switch self {
        case .auto: return "We'll choose a recommended split for you."
        case .fullBody: return "Train your whole body each workout."
        case .upperLowerFull: return "Alternate upper, lower and full-body workouts."
        case .pushPullLegs: return "Train push, pull and legs on separate days."
        }
    }
}

extension GeneratorExperience {
    var title: String { rawValue.capitalized }
    var blurb: String {
        switch self {
        case .beginner: return "Under a year of consistent lifting. Lower volume, a bit further from failure."
        case .intermediate: return "One to three years. Moderate volume and longer blocks."
        case .advanced: return "Several years. Higher volume and the longest blocks."
        }
    }
}

extension RepProgression {
    var title: String {
        switch self {
        case .auto: return "Recommended"
        case .staticReps: return "Static"
        case .linear: return "Linear"
        case .reverseLinear: return "Reverse linear"
        case .undulating: return "Undulating"
        }
    }
    var blurb: String {
        switch self {
        case .auto: return "Chosen from your goal."
        case .staticReps: return "Keep the same rep targets each week."
        case .linear: return "Gradually decrease reps and increase weight over the block."
        case .reverseLinear: return "Gradually increase reps and decrease weight over the block."
        case .undulating: return "Alternate lower reps with heavier weight and higher reps with lighter weight."
        }
    }
}

extension RIRProgression {
    var title: String {
        switch self {
        case .auto: return "Recommended"
        case .staticRIR: return "Static"
        case .varied: return "Varied"
        }
    }
    var blurb: String {
        switch self {
        case .auto: return "Start further from failure and get closer as the block goes on."
        case .staticRIR: return "Keep the same RIR targets every week."
        case .varied: return "Cycle RIR targets up and down from week to week."
        }
    }
}
