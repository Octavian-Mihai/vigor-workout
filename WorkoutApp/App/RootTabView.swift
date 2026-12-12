import SwiftUI
import SwiftData

struct RootTabView: View {
    @StateObject private var sessionStore = ActiveSessionStore()
    @StateObject private var health = HealthKitService()
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppTheme.self) private var appTheme
    @Query(sort: \WorkoutSession.startDate, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Program.createdAt) private var programs: [Program]
    @Query(sort: \BodyWeightEntry.date) private var bodyWeights: [BodyWeightEntry]
    @AppStorage("restTimerHaptics") private var restTimerHaptics = true
    @AppStorage(RunningVisibility.showTabKey) private var showRunningTab = true
    @AppStorage(RunningVisibility.showActivityKey) private var showRunningActivity = true
    @AppStorage(StressVisibility.showAnalysisKey) private var showStressAnalysis = true
    @AppStorage("hasSeenAppGuide") private var hasSeenAppGuide = false
    @State private var tour = AppTourController()
    @State private var widgetRefreshTask: Task<Void, Never>?

    private var accent: Color {
        appTheme.accent
    }

    var body: some View {
        let _ = LaunchMetrics.mark("root view body")
        TabView(selection: $tour.selectedTab) {
            HomeView()
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(AppTab.home)

            WorkoutTabView()
                .tabItem { Label("Workout", systemImage: "figure.strengthtraining.traditional") }
                .tag(AppTab.workout)

            if showRunningTab {
                RunningView()
                    .tabItem { Label("Cardio", systemImage: "figure.run") }
                    .tag(AppTab.running)
            }

            InfoView()
                .tabItem { Label("Info", systemImage: "chart.bar.fill") }
                .tag(AppTab.info)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
        }
        .environmentObject(sessionStore)
        .environmentObject(health)
        .environment(tour)
        .overlay {
            if tour.isActive {
                AppTourOverlay(
                    tour: tour,
                    showRunningTab: showRunningTab,
                    showStressAnalysis: showStressAnalysis,
                    accent: accent,
                    cardFill: appTheme.cardFill,
                    cardBorder: appTheme.cardBorder
                ) {
                    hasSeenAppGuide = true
                }
            }
        }
        .coordinateSpace(name: TourCoordinateSpace.name)
        .modifier(CheckInReminderSync())
        .onAppear {
            LaunchMetrics.mark("root appeared")
            if !hasSeenAppGuide && !ScreenshotDefaults.isActive && !tour.isActive {
                tour.start()
            }
        }
        .onChange(of: tour.selectedTab) { _, _ in
            if tour.isActive {
                tour.requestFrameRefresh()
            }
        }
        .onChange(of: showRunningTab) { _, visible in
            if !visible, tour.selectedTab == .running {
                tour.selectedTab = .workout
                if tour.isActive, tour.step == .running {
                    tour.advance(showRunningTab: false)
                }
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { sessionStore.isPresented && sessionStore.controller != nil },
            set: { presented in
                if presented {
                    sessionStore.isPresented = true
                } else {
                    sessionStore.minimize()
                }
            }
        )) {
            if let controller = sessionStore.controller {
                NavigationStack {
                    LiveSessionView(
                        controller: controller,
                        onMinimize: { sessionStore.minimize() },
                        onFinished: { sessionStore.finish() },
                        onDiscard: { sessionStore.discard() }
                    )
                }
                .environment(\.modelContext, modelContext)
                .environmentObject(sessionStore)
                .environmentObject(health)
                .tint(accent)
            }
        }
        .sheet(isPresented: $sessionStore.showStalePrompt) {
            if let controller = sessionStore.controller {
                StaleWorkoutSheet(
                    controller: controller,
                    onSave: { seconds in sessionStore.saveStale(context: modelContext, durationSeconds: seconds) },
                    onContinue: { sessionStore.continueStale() },
                    onDiscard: { sessionStore.discard() }
                )
            }
        }
        .overlay(alignment: .bottom) {
            if sessionStore.isMinimized, let controller = sessionStore.controller {
                ResumeSessionPill(
                    controller: controller,
                    accent: accent,
                    hapticsEnabled: restTimerHaptics
                ) {
                    sessionStore.resume()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 56)
            }
        }
        .task(id: bodyWeights.last?.date) {
            if let latest = bodyWeights.last {
                AssistedLoad.noteBodyWeight(kilograms: latest.kilograms, date: latest.date)
            }
        }
        .task {
            sessionStore.restoreIfNeeded(context: modelContext)
        }
        .task {
            // Let the first screen draw before the slow work (Health queries, widget stats) starts.
            try? await Task.sleep(for: .milliseconds(1200))
            guard !Task.isCancelled else { return }
            LaunchMetrics.mark("deferred work start")
            if health.isAvailable {
                await health.requestAndLoad()
            }
            LaunchMetrics.mark("health loaded")
            refreshWidgetSnapshot()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                sessionStore.controller?.persistNow()
            }
            if phase == .active {
                sessionStore.checkStale()
                refreshWidgetSnapshot()
                if let controller = sessionStore.controller, controller.timerRunning {
                    if RestTimerService.shared.syncFromWallClock() {
                        controller.restRemaining = 0
                        controller.timerRunning = false
                        controller.restCompletedPulse += 1
                        controller.stopTimer()
                    } else {
                        controller.restRemaining = RestTimerService.shared.remainingSeconds()
                    }
                }
            }
        }
        .onChange(of: sessionStore.isPresented) { _, presented in
            if !presented && sessionStore.controller == nil {
                refreshWidgetSnapshot()
            }
        }
        .onChange(of: sessions.count) { _, _ in
            refreshWidgetSnapshot()
        }
        .onChange(of: health.cardioWorkouts.count) { _, _ in
            refreshWidgetSnapshot()
        }
        .onChange(of: showRunningTab) { _, _ in
            refreshWidgetSnapshot()
        }
        .onChange(of: showRunningActivity) { _, _ in
            refreshWidgetSnapshot()
        }
        .onChange(of: showStressAnalysis) { _, _ in
            refreshWidgetSnapshot()
        }
    }

    /// Coalesces bursts of triggers (launch, scene change, Health load) into one snapshot write.
    private func refreshWidgetSnapshot() {
        widgetRefreshTask?.cancel()
        widgetRefreshTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            writeWidgetSnapshot()
            LaunchMetrics.mark("widget snapshot written")
        }
    }

    private func writeWidgetSnapshot() {
        WidgetSnapshotSync.write(
            sessions: sessions,
            programs: programs,
            cardioWorkouts: health.cardioWorkouts,
            runDates: health.activityRunDays,
            restingHeartRate: health.restingHeartRate,
            maxHeartRate: health.maxHeartRate,
            accentHex: appTheme.accent.toHex(),
            showsRunningActivity: showRunningActivity,
            showsStressAnalysis: showStressAnalysis
        )
    }
}

struct ResumeSessionPill: View {
    @ObservedObject var controller: SessionController
    let accent: Color
    var hapticsEnabled: Bool
    var onResume: () -> Void

    var body: some View {
        Button(action: onResume) {
            HStack(spacing: 10) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(controller.programDay?.name ?? "Empty workout")
                        .font(.subheadline.weight(.semibold))
                    if controller.timerRunning {
                        Text("Rest \(Formatters.duration(controller.restRemaining))")
                            .font(.caption.monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .animation(.snappy, value: controller.restRemaining)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("\(controller.loggedSetCount) sets · tap to resume")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            .padding(12)
            .opaqueCard()
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: hapticsEnabled ? controller.restCompletedPulse : 0)
        .onChange(of: controller.restCompletedPulse) { _, pulse in
            if pulse > 0 {
                RestTimerSound.play()
            }
        }
    }
}
