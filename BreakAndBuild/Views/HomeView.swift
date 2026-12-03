import SwiftUI
import SwiftData
import WidgetKit

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\Tracker.sortOrder), SortDescriptor(\Tracker.createdAt)])
    private var trackers: [Tracker]

    @AppStorage("hasCompletedOnboarding") private var hasOnboarded = false
    @State private var showingAdd = false
    @State private var showingReminders = false
    @State private var showOnboarding = false
    @State private var path = NavigationPath()
    @State private var trackerPendingDeletion: Tracker?
    @State private var didRunLaunchTasks = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    private var updater: UpdateChecker { .shared }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if trackers.isEmpty {
                    EmptyStateView { showingAdd = true }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            trackerSection(title: "Breakin' Bad", list: breaking) {
                                HeisenbergMark().frame(width: 22, height: 22)
                            }
                            trackerSection(title: "Buildin' Good", list: building) {
                                DragonBallsMark().frame(width: 24, height: 24)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                if let version = updater.availableVersion {
                    UpdateBanner(version: version) {
                        openURL(updater.storeURL)
                    } onDismiss: {
                        withAnimation(.easeOut(duration: 0.2)) { updater.dismiss() }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.25), value: updater.availableVersion)
            .task { await updater.checkIfNeeded() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await updater.checkIfNeeded() } }
            }
            .navigationTitle("Newyu")
            .navigationDestination(for: Tracker.self) { tracker in
                TrackerDetailView(tracker: tracker)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingReminders = true
                    } label: {
                        Image(systemName: "bell")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) { AddTrackerView() }
            .sheet(isPresented: $showingReminders) { RemindersSettingsView() }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView {
                    hasOnboarded = true
                    showOnboarding = false
                }
            }
            .confirmationDialog(
                "Delete \(trackerPendingDeletion?.name ?? "this counter")?",
                isPresented: Binding(
                    get: { trackerPendingDeletion != nil },
                    set: { if !$0 { trackerPendingDeletion = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete counter and its history", role: .destructive) {
                    if let tracker = trackerPendingDeletion {
                        context.delete(tracker)
                        WidgetCenter.shared.reloadAllTimelines()
                        ReminderScheduler.reschedule(context: context)
                    }
                    trackerPendingDeletion = nil
                }
            }
            .task { await runLaunchTasks() }
        }
    }

    // `break` is a reserved word, so break-mode trackers are "not build".
    private var breaking: [Tracker] { trackers.filter { $0.mode != .build } }
    private var building: [Tracker] { trackers.filter { $0.mode == .build } }

    @ViewBuilder
    private func trackerSection<Icon: View>(title: String, list: [Tracker],
                                            @ViewBuilder icon: () -> Icon) -> some View {
        if !list.isEmpty {
            HStack(spacing: 8) {
                icon()
                Text(title)
                    .font(.title3.bold())
                Spacer()
                Text("\(list.count)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 4)
            .padding(.top, 10)

            ForEach(list) { tracker in
                trackerRow(for: tracker)
            }
        }
    }

    private func trackerRow(for tracker: Tracker) -> some View {
        ZStack(alignment: .trailing) {
            NavigationLink(value: tracker) {
                TrackerCardView(tracker: tracker)
            }
            .buttonStyle(.plain)

            CheckInButton(tracker: tracker)
                .padding(.trailing, 14)
        }
        .contextMenu {
            Button(role: .destructive) {
                trackerPendingDeletion = tracker
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    @MainActor
    private func runLaunchTasks() async {
        // NavigationStack re-fires the root view's .task on every pop back to
        // home; launch work must only ever run once per process.
        guard !didRunLaunchTasks else { return }
        didRunLaunchTasks = true
        #if DEBUG
        if LaunchFlags.seedDemo {
            DemoData.seed(into: context)
        }
        if LaunchFlags.showOnboarding {
            hasOnboarded = false
        }
        #endif
        showOnboarding = !hasOnboarded
        #if DEBUG
        var launchDescriptor: FetchDescriptor<Tracker>? {
            if LaunchFlags.openGrace {
                var d = FetchDescriptor<Tracker>(
                    predicate: #Predicate { $0.modeRaw == "build" && $0.weeklyTarget == 7 },
                    sortBy: [SortDescriptor(\.sortOrder)]
                )
                d.fetchLimit = 1
                return d
            }
            if LaunchFlags.openBuild {
                var d = FetchDescriptor<Tracker>(
                    predicate: #Predicate { $0.modeRaw == "build" },
                    sortBy: [SortDescriptor(\.sortOrder)]
                )
                d.fetchLimit = 1
                return d
            }
            if LaunchFlags.openFirstTracker {
                var d = FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.sortOrder)])
                d.fetchLimit = 1
                return d
            }
            return nil
        }
        if let descriptor = launchDescriptor {
            // A push during the launch transition can be dropped and the path
            // written back to empty, so retry until the stack accepts it.
            for _ in 0..<6 {
                try? await Task.sleep(for: .milliseconds(500))
                if path.isEmpty, let first = try? context.fetch(descriptor).first {
                    path.append(first)
                } else if !path.isEmpty {
                    break
                }
            }
        }
        #endif
        ReminderScheduler.reschedule(context: context)
    }
}

struct EmptyStateView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "sunrise.fill")
                .font(.system(size: 56))
                .foregroundStyle(.orange.gradient)
            Text("What are you changing?")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text("Break a bad habit or build a good one — then watch the days add up. Every win stays, even when you slip.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Button(action: onAdd) {
                Label("Start your first tracker", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
#Preview {
    HomeView()
        .modelContainer(DemoData.previewContainer)
}
#endif
