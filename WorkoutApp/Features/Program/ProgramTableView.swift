import SwiftUI
import SwiftData

/// Color-coded overview of a whole program: a card per day, exercises tagged by
/// muscle region, with details and days that can be hidden.
struct ProgramTableView: View {
    @Bindable var program: Program
    @Environment(\.modelContext) private var modelContext
    @Environment(AppTheme.self) private var theme

    @AppStorage("programTableShowRest") private var showRest = false
    @AppStorage("programTableShowMuscles") private var showMuscles = true
    @AppStorage("programTableShowEquipment") private var showEquipment = false

    @State private var collapsedDays: Set<UUID> = []
    @State private var showRename = false
    @State private var draftName = ""

    private var days: [ProgramDay] { program.orderedDays }

    static let regions: [(name: String, color: Color)] = [
        ("Chest", .blue), ("Back", .teal), ("Arms", .purple), ("Lower body", .green), ("Trunk", .orange)
    ]

    /// Overview-only split of "Upper body" into push (chest, front/side delts) and pull (back, rear delts).
    private func region(of muscle: String) -> String {
        guard let group = MuscleGroup.parse(muscle) else { return "Other" }
        switch group {
        case .chest, .anteriorDelts, .lateralDelts: return "Chest"
        case .lats, .rhomboids, .traps, .posteriorDelts: return "Back"
        default: return group.region
        }
    }

    private func color(for ex: DayExercise) -> Color {
        for m in ex.primaryMuscles {
            let name = region(of: m)
            if let hit = Self.regions.first(where: { $0.name == name }) { return hit.color }
        }
        return .gray
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                legend
                ForEach(Array(days.enumerated()), id: \.element.uuid) { index, day in
                    dayCard(day, number: index + 1)
                }
                if days.isEmpty {
                    Text("No days yet. Use ⋯ → Edit days & exercises to add some.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
        .background(theme.groupedBackground.ignoresSafeArea())
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Section("Show") {
                        Toggle("Muscles", isOn: $showMuscles)
                        Toggle("Rest", isOn: $showRest)
                        Toggle("Equipment", isOn: $showEquipment)
                    }
                    Section("Days") {
                        Button("Collapse all days") { collapsedDays = Set(days.map(\.uuid)) }
                        Button("Expand all days") { collapsedDays = [] }
                    }
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("Overview options")
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        draftName = program.name
                        showRename = true
                    } label: {
                        Label("Rename program", systemImage: "pencil")
                    }
                    NavigationLink {
                        ProgramEditorView(program: program)
                    } label: {
                        Label("Edit days & exercises", systemImage: "list.bullet")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Program actions")
            }
        }
        .alert("Rename program", isPresented: $showRename) {
            TextField("Program name", text: $draftName)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    program.name = trimmed
                    try? modelContext.save()
                }
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 12) {
            ForEach(Self.regions, id: \.name) { r in
                HStack(spacing: 5) {
                    Circle().fill(r.color).frame(width: 9, height: 9)
                    Text(r.name).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func dayCard(_ day: ProgramDay, number: Int) -> some View {
        let collapsed = collapsedDays.contains(day.uuid)
        let exercises = day.orderedExercises
        let sets = exercises.reduce(0) { $0 + max($1.targetSets, 0) }
        return VStack(spacing: 0) {
            Button {
                withAnimation(.snappy) {
                    if collapsed { collapsedDays.remove(day.uuid) } else { collapsedDays.insert(day.uuid) }
                }
            } label: {
                HStack(spacing: 10) {
                    Text("\(number)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(theme.accent, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(day.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("\(exercises.count) exercises · \(sets) sets")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(collapsed ? 0 : 90))
                }
                .padding(14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if !collapsed {
                Divider()
                if exercises.isEmpty {
                    Text("No exercises")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(14)
                }
                ForEach(exercises, id: \.persistentModelID) { ex in
                    exerciseRow(ex)
                }
            }
        }
        .opaqueCard()
    }

    private func exerciseRow(_ ex: DayExercise) -> some View {
        let tint = color(for: ex)
        return HStack(alignment: .center, spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(tint)
                .frame(width: 4)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    if ex.supersetGroupID != nil {
                        Image(systemName: "link").font(.caption2).foregroundStyle(theme.accent)
                    }
                    Text(ex.name).font(.subheadline.weight(.semibold))
                }
                if showMuscles || showRest || showEquipment {
                    HStack(spacing: 6) {
                        if showMuscles {
                            ForEach(ex.primaryMuscles, id: \.self) { m in
                                Text(m)
                                    .font(.caption2.weight(.medium))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(tint.opacity(0.18), in: Capsule())
                                    .foregroundStyle(tint)
                            }
                        }
                        if showEquipment {
                            Text(ex.equipment.rawValue.capitalized)
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        if showRest {
                            Text("Rest " + Formatters.duration(ex.restSeconds ?? ExerciseRestDefaults.seconds(for: ex, fallback: 90)))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Spacer(minLength: 8)
            Text("\(ex.targetSets) × \(ex.targetReps)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }
}
