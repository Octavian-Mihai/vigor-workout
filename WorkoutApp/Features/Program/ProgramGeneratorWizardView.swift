import SwiftUI
import SwiftData

/// "Smart Generation": a short questionnaire, then a generated, periodized program.
/// Every question has a recommended default, so tapping Next all the way through works.
struct ProgramGeneratorWizardView: View {
    var onCreated: (Program) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppTheme.self) private var theme
    @Query(sort: \Program.createdAt) private var programs: [Program]

    @State private var inputs = GeneratorInputs()
    @State private var step: WizardStep = .goal
    @State private var wantsAdvanced = false
    @State private var generated: GeneratedProgram?
    @State private var completedChecks = 0

    @AppStorage("weightUnit") private var weightUnitRaw = WeightUnit.lb.rawValue
    @AppStorage("generatorGymType") private var savedGymType = GymType.commercial.rawValue
    @AppStorage("generatorHomeGear") private var savedHomeGear = ""

    enum WizardStep: Int, CaseIterable {
        case goal, days, split, time, gymType, homeGear, experience, focus, advancedGate, advanced, name, generate

        var title: String {
            switch self {
            case .goal: return "What is your primary goal?"
            case .days: return "How many times per week would you like to train?"
            case .split: return "How do you prefer to structure your training?"
            case .time: return "How much time would you like to budget per session?"
            case .gymType: return "Where will you train?"
            case .homeGear: return "Which equipment do you have?"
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
        WizardStep.allCases.filter {
            ($0 != .advanced || wantsAdvanced) && ($0 != .homeGear || inputs.gymType == .home)
        }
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
            .background(theme.groupedBackground.ignoresSafeArea())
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
        .tint(theme.accent)
        .preferredColorScheme(theme.resolvedColorScheme)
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
        case .gymType:
            OptionCard(
                title: "Commercial gym",
                subtitle: "We'll assume you have access to all the equipment you need.",
                selected: inputs.gymType == .commercial
            ) { inputs.gymType = .commercial }
            OptionCard(
                title: "Home gym",
                subtitle: "You tell us what equipment you have, and we only pick exercises you can do.",
                selected: inputs.gymType == .home
            ) { inputs.gymType = .home }
        case .homeGear:
            homeGearList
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

    private var homeGearList: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Exercises that need gear you don't have are left out.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                Button("Select all") { inputs.homeGear = Set(GymEquipment.allCases) }
                Button("Clear") { inputs.homeGear = [] }
                Spacer()
                Text("\(inputs.homeGear.count) of \(GymEquipment.allCases.count) selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.semibold))
            ForEach(GymEquipment.Group.allCases) { group in
                VStack(alignment: .leading, spacing: 8) {
                    Text(group.rawValue).font(.headline)
                    ForEach(GymEquipment.items(in: group)) { item in
                        let isOn = inputs.homeGear.contains(item)
                        OptionCard(title: item.title, subtitle: nil, selected: isOn, multi: true) {
                            if isOn { inputs.homeGear.remove(item) } else { inputs.homeGear.insert(item) }
                        }
                    }
                }
            }
            if inputs.homeGear.isEmpty {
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
                .background(current == value ? theme.accent : theme.mutedFill, in: Circle())
                .foregroundStyle(current == value ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label): \(muscle.rawValue)")
        .accessibilityAddTraits(current == value ? .isSelected : [])
    }

    private var workingWeeks: Int { ProgramGenerator.workingWeeks(inputs) }

    private var advancedForm: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Everything here has a recommended default. Change only what you care about.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            AdvancedSection(
                title: "Sets per exercise",
                detail: "How many hard sets you do on each exercise. More sets per exercise means fewer exercises fit in your session."
            ) {
                Stepper(
                    value: Binding(get: { inputs.setsPerExercise ?? 3 }, set: { inputs.setsPerExercise = $0 }),
                    in: 2...6
                ) {
                    Text(inputs.setsPerExercise.map { "\($0) sets" } ?? "Recommended (about 3)")
                        .font(.body.weight(.semibold))
                }
                if inputs.setsPerExercise != nil {
                    Button("Use recommended") { inputs.setsPerExercise = nil }.font(.footnote)
                }
            }

            AdvancedSection(
                title: "Compound vs. isolation",
                detail: "Compound lifts train several muscles at once (squat, bench press, rows). Isolation lifts train one (curls, lateral raises). Leaning compound saves time; leaning isolation adds targeted volume."
            ) {
                let share = ProgramGenerator.resolvedCompoundShare(inputs)
                Text("\(Int((share * 100).rounded()))% compound | \(Int(((1 - share) * 100).rounded()))% isolation")
                    .font(.body.weight(.semibold))
                Text(inputs.compoundShare == nil ? "Recommended for \(compoundReason). Measured in working sets, not exercise count." : "Custom balance, measured in working sets.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Slider(
                    value: Binding(
                        get: { ProgramGenerator.resolvedCompoundShare(inputs) },
                        set: { inputs.compoundShare = $0 }
                    ),
                    in: 0.5...0.9,
                    step: 0.05
                )
                .accessibilityLabel("Compound versus isolation balance")
                HStack {
                    Text("More isolation"); Spacer(); Text("More compound")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                if inputs.compoundShare != nil {
                    Button("Use recommended") { inputs.compoundShare = nil }.font(.footnote)
                }
            }

            AdvancedSection(
                title: "Rep targets across the block",
                detail: "How your target reps change from week to week. Each example shows an 8-rep lift over your \(workingWeeks) training weeks."
            ) {
                ForEach(RepProgression.allCases) { style in
                    OptionCard(
                        title: style == .auto ? "Recommended: \(ProgramGenerator.resolvedRepProgression(inputs).title)" : style.title,
                        subtitle: (style == .auto ? recommendedRepReason : style.blurb) + "\n" + repExample(style),
                        selected: inputs.repProgression == style
                    ) { inputs.repProgression = style }
                }
            }

            AdvancedSection(
                title: "Effort across the block (RIR)",
                detail: "RIR means reps in reserve: how many more reps you could have done. RIR 2 = stop with 2 left in the tank; RIR 0 = all-out. Each example shows a lift that starts at RIR 2."
            ) {
                ForEach(RIRProgression.allCases) { style in
                    OptionCard(
                        title: style == .auto ? "Recommended" : style.title,
                        subtitle: style.blurb + "\n" + rirExample(style),
                        selected: inputs.rirProgression == style
                    ) { inputs.rirProgression = style }
                }
            }

            AdvancedSection(
                title: "Block length and deload",
                detail: "A block is a run of training weeks. A deload is a lighter final week (about half the sets, far from failure) so you recover before the next block."
            ) {
                Stepper(
                    value: Binding(get: { workingWeeks }, set: { inputs.workingWeeks = $0 }),
                    in: 3...8
                ) {
                    Text("\(workingWeeks) training weeks").font(.body.weight(.semibold))
                }
                Toggle("Finish with a deload week", isOn: $inputs.includeDeload)
            }
        }
    }

    /// Why the recommended rep style fits the goal chosen earlier.
    private var compoundReason: String {
        if inputs.experience == .beginner { return "beginners: compounds build the most for your time" }
        switch inputs.goal {
        case .strength: return "a strength focus: heavy compounds first, little accessory work"
        case .both: return "muscle and strength: mostly compounds, with isolation to fill the gaps"
        case .hypertrophy: return "muscle growth: more isolation volume with less fatigue and joint stress"
        }
    }

    private var recommendedRepReason: String {
        switch ProgramGenerator.resolvedRepProgression(inputs) {
        case .linear:
            return "Best for your strength goal: reps come down as the weight goes up, building toward heavy sets."
        case .undulating:
            return "Best for strength and size together: heavier low-rep weeks alternate with lighter high-rep weeks."
        default:
            return "Best for your size goal: same reps each week, and you add weight or reps as you get stronger."
        }
    }

    private func repExample(_ style: RepProgression) -> String {
        let resolved = style == .auto ? ProgramGenerator.resolvedRepProgression(inputs) : style
        let reps = (0..<workingWeeks).map { ProgramGenerator.reps(base: 8, week: $0, of: workingWeeks, style: resolved) }
        let prefix = style == .auto ? "For your goal (\(resolved.title.lowercased())): " : "Reps: "
        return prefix + reps.map(String.init).joined(separator: " → ") + "\n" + weightExample(reps: reps)
    }

    /// The same lift week by week: reps and RIR from the current choices, the weight that keeps effort equal
    /// at each rep and RIR target (starting from 8 reps at 80 kg / 175 lb), and the volume
    /// (sets × reps × weight) that results.
    private func weightExample(reps: [Int]) -> String {
        let unit = WeightUnit(rawValue: weightUnitRaw) ?? .lb
        let baseWeight: Double = unit == .kg ? 80 : 175
        let step: Double = unit == .kg ? 2.5 : 5
        let sets = inputs.setsPerExercise ?? 3
        let rirs = (0..<reps.count).map {
            ProgramGenerator.rir(base: 2, week: $0, of: reps.count, style: inputs.rirProgression)
        }
        let oneRM = baseWeight * (1 + Double(reps[0] + rirs[0]) / 30.0)
        let weights = zip(reps, rirs).map { rep, rir in
            max((oneRM / (1 + Double(rep + rir) / 30.0) / step).rounded() * step, step)
        }
        let volumes = zip(reps, weights).map { Int(Double(sets * $0) * $1) }
        let rirLine = "RIR: " + rirs.map(String.init).joined(separator: " → ")
        let weightLine = "Weight: " + weights.map { Formatters.trimmedNumber($0, decimals: 1) }.joined(separator: " → ") + " \(unit.rawValue)"
        let volumeLine = "Volume: " + volumes.map { $0.formatted() }.joined(separator: " → ") + " \(unit.rawValue) (\(sets) sets)"
        return [rirLine, weightLine, volumeLine].joined(separator: "\n")
    }

    private func rirExample(_ style: RIRProgression) -> String {
        let values = (0..<workingWeeks).map { ProgramGenerator.rir(base: 2, week: $0, of: workingWeeks, style: style) }
        return "RIR: " + values.map(String.init).joined(separator: " → ")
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
                .opaqueCard()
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
        .opaqueCard()
    }

    // MARK: Actions

    private var canAdvance: Bool {
        switch step {
        case .homeGear: return !inputs.homeGear.isEmpty
        case .name: return !inputs.name.trimmingCharacters(in: .whitespaces).isEmpty
        case .generate: return generated != nil
        default: return true
        }
    }

    private func next() {
        if step == .generate {
            guard let generated else { return }
            let program = ProgramGenerator.insert(generated, context: modelContext, existingPrograms: programs, inputs: inputs)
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
        inputs.gymType = GymType(rawValue: savedGymType) ?? .commercial
        let items = savedHomeGear.split(separator: ",").compactMap { GymEquipment(rawValue: String($0)) }
        if !items.isEmpty { inputs.homeGear = Set(items) }
    }

    private func persistEquipment() {
        savedGymType = inputs.gymType.rawValue
        savedHomeGear = inputs.homeGear.map(\.rawValue).sorted().joined(separator: ",")
    }
}

// MARK: - Option card

private struct AdvancedSection<Content: View>: View {
    let title: String
    let detail: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            Text(detail).font(.footnote).foregroundStyle(.secondary)
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opaqueCard()
    }
}

private struct OptionCard: View {
    @Environment(AppTheme.self) private var theme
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
                    .foregroundStyle(selected ? theme.accent : Color.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .opaqueCard()
            .overlay(RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous).strokeBorder(selected ? theme.accent : .clear, lineWidth: 2))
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
        case .upperLower: return "Upper / Lower"
        case .upperLowerFull: return "Upper / Lower / Full body"
        case .chestBackArmsLegs: return "Chest & Back / Shoulders & Arms / Legs"
        case .bodyPart: return "Body-part split"
        case .pushPullLegs: return "Push / Pull / Legs"
        }
    }
    var blurb: String {
        switch self {
        case .auto: return "We'll choose a recommended split for you."
        case .fullBody: return "Train your whole body each workout."
        case .upperLower: return "Alternate upper-body and lower-body days."
        case .chestBackArmsLegs: return "Chest and back together, shoulders with biceps and triceps (arms), and a legs day."
        case .bodyPart: return "One area per day: chest, back, shoulders, arms, legs. Best at 5 days."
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
