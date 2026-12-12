import SwiftUI
import SwiftData

/// Home card that appears once a training block is finished.
struct BlockReviewCard: View {
    let program: Program
    let pending: PendingBlockReview
    @Environment(AppTheme.self) private var theme
    @State private var showReview = false

    var body: some View {
        Button {
            showReview = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "flag.checkered")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Block \(pending.blockNumber) complete")
                        .font(.subheadline.weight(.bold))
                    Text("See how your lifts moved and plan the next block.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .fullScreenCover(isPresented: $showReview) {
            BlockReviewView(program: program, pending: pending)
        }
    }
}

struct BlockReviewView: View {
    let program: Program
    let pending: PendingBlockReview

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppTheme.self) private var theme
    @Query(sort: \WorkoutSession.startDate, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Program.createdAt) private var programs: [Program]
    @AppStorage("weightUnit") private var weightUnitRaw = WeightUnit.lb.rawValue

    @State private var freshExercises = false
    @State private var repStyle: RepProgression = .linear

    private var unit: WeightUnit { WeightUnit(rawValue: weightUnitRaw) ?? .lb }

    private var summary: BlockSummary {
        BlockSummaryBuilder.build(
            program: program,
            sessions: sessions,
            blockNumber: pending.blockNumber,
            start: pending.start,
            end: pending.end
        )
    }

    private var canGenerate: Bool { program.generatorInputs != nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    statsCard
                    liftsCard
                    nextBlockCard
                }
                .padding(16)
            }
            .background(theme.groupedBackground.ignoresSafeArea())
            .navigationTitle("Block \(pending.blockNumber) review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .tint(theme.accent)
        .preferredColorScheme(theme.resolvedColorScheme)
        .onAppear {
            if let inputs = program.generatorInputs {
                repStyle = NextBlockPlanner.suggestedRepStyle(after: ProgramGenerator.resolvedRepProgression(inputs))
            }
        }
    }

    // MARK: Sections

    private var statsCard: some View {
        let s = summary
        return VStack(alignment: .leading, spacing: 12) {
            Text(program.name)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 0) {
                stat("\(s.sessionsDone)/\(s.sessionsPlanned)", "Workouts")
                stat("\(s.totalSets)", "Sets")
                stat(volumeText(s.volumeKg), "Volume")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opaqueCard()
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.bold).monospacedDigit())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func volumeText(_ kg: Double) -> String {
        let value = unit.fromKg(kg)
        if value >= 1000 { return Formatters.trimmedNumber(value / 1000, decimals: 1) + "k \(unit.rawValue)" }
        return "\(Formatters.trimmedNumber(value, decimals: 0)) \(unit.rawValue)"
    }

    @ViewBuilder
    private var liftsCard: some View {
        let s = summary
        VStack(alignment: .leading, spacing: 10) {
            Text("Strength this block")
                .font(.headline)
            if s.lifts.isEmpty {
                Text("Not enough logged weight to compare yet. Strength change needs an exercise logged in at least two working weeks.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(s.improved) { lift in liftRow(lift) }
                if !s.stalled.isEmpty {
                    Divider()
                    Text("Stalled")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    ForEach(s.stalled) { lift in liftRow(lift) }
                    Text("Little or no gain. Try new variations or a different rep style next block.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("Based on your estimated one-rep max, counting reps in reserve. The deload week is left out.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opaqueCard()
    }

    private func liftRow(_ lift: LiftBlockChange) -> some View {
        HStack {
            Text(lift.name)
                .font(.subheadline)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text("\(unit.formatNumber(lift.startOneRM, decimals: 0)) → \(unit.formatNumber(lift.endOneRM, decimals: 0))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Text(percentText(lift.percent))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(lift.isStalled ? Color.orange : Color.green)
                .frame(minWidth: 56, alignment: .trailing)
        }
    }

    private func percentText(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        return (rounded > 0 ? "+" : "") + Formatters.trimmedNumber(rounded, decimals: 1) + "%"
    }

    private var nextBlockCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Next block")
                .font(.headline)

            if canGenerate {
                Picker("Exercises", selection: $freshExercises) {
                    Text("Same exercises").tag(false)
                    Text("New exercises").tag(true)
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Rep style")
                    Spacer()
                    Picker("Rep style", selection: $repStyle) {
                        ForEach(RepProgression.allCases.filter { $0 != .auto }) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.menu)
                }
                Text("Your weights carry over: the app starts each lift from how last block ended.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    createNextBlock()
                } label: {
                    Text("Generate block \(pending.blockNumber + 1)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }

            Button {
                NextBlockPlanner.repeatBlock(program, finishedBlock: pending.blockNumber)
                try? modelContext.save()
                dismiss()
            } label: {
                Text("Repeat this block")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)

            if !canGenerate {
                Text("This program was imported or built by hand, so it can only repeat. Programs made with Smart Generation can also build a new block.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button("Skip for now") {
                program.reviewedBlock = max(program.reviewedBlock, pending.blockNumber)
                try? modelContext.save()
                dismiss()
            }
            .font(.footnote)
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opaqueCard()
    }

    private func createNextBlock() {
        NextBlockPlanner.generateNextBlock(
            from: program,
            finishedBlock: pending.blockNumber,
            freshExercises: freshExercises,
            repStyle: repStyle,
            context: modelContext,
            existingPrograms: programs
        )
        dismiss()
    }
}
