import SwiftUI
import SwiftData
import WidgetKit

struct AddTrackerView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var mode: TrackerMode = .`break`
    @State private var name = ""
    @State private var iconName = "leaf.fill"
    @State private var colorName = "teal"
    @State private var lastOccurrence = Date.now
    @State private var weeklyTarget = 7
    @State private var whyText = ""
    @State private var showingPaywall = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mode", selection: $mode) {
                        ForEach(TrackerMode.allCases) { m in
                            Text(m.addModeLabel).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    TextField(mode.addNamePrompt, text: $name)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(TrackerSuggestion.suggestions(for: mode)) { suggestion in
                                Chip(
                                    label: suggestion.name,
                                    isSelected: name == suggestion.name,
                                    tint: TrackerPalette.color(named: suggestion.colorName)
                                ) {
                                    name = suggestion.name
                                    iconName = suggestion.icon
                                    colorName = suggestion.colorName
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } footer: {
                    Text(mode.suggestionFooter)
                }

                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 10)], spacing: 10) {
                        ForEach(TrackerSuggestion.icons, id: \.self) { icon in
                            Button {
                                iconName = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.body.weight(.medium))
                                    .frame(width: 44, height: 44)
                                    .foregroundStyle(iconName == icon ? .white : .primary)
                                    .background(
                                        Circle().fill(iconName == icon
                                            ? AnyShapeStyle(selectedTint.gradient)
                                            : AnyShapeStyle(Color(.tertiarySystemFill)))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Color") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 10)], spacing: 10) {
                        ForEach(TrackerPalette.allCases) { palette in
                            Button {
                                colorName = palette.rawValue
                            } label: {
                                ZStack {
                                    if colorName == palette.rawValue {
                                        Circle()
                                            .strokeBorder(palette.color, lineWidth: 2)
                                            .frame(width: 44, height: 44)
                                    }
                                    Circle()
                                        .fill(palette.color.gradient)
                                        .frame(width: 34, height: 34)
                                }
                                .frame(width: 44, height: 44)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    if Momentum.shared.isUnlocked {
                        TextField("The reason that pulls you through…", text: $whyText, axis: .vertical)
                            .lineLimit(2...4)
                    } else {
                        Button {
                            showingPaywall = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "heart.text.square.fill").foregroundStyle(.pink)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Add your why").foregroundStyle(.primary)
                                    Text("Resurfaced when the urge hits")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "lock.fill").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Your why")
                } footer: {
                    Text(Momentum.shared.isUnlocked
                         ? "The Momentum resurfaces this at your riskiest moments."
                         : "Part of The Momentum.")
                }

                if mode == .build {
                    Section {
                        Picker("Goal", selection: $weeklyTarget) {
                            Text("Every day").tag(7)
                            ForEach([6, 5, 4, 3, 2], id: \.self) { n in
                                Text("\(n) days a week").tag(n)
                            }
                        }
                    } header: {
                        Text("How often?")
                    } footer: {
                        Text(weeklyTarget == 7
                             ? "Your streak counts consecutive days you check in."
                             : "Your streak counts weeks where you check in \(weeklyTarget) times — rest days don't break it.")
                    }
                }

                Section {
                    DatePicker(mode.startDateLabel, selection: $lastOccurrence, in: ...Date.now)
                } footer: {
                    Text(mode.startDateFooter)
                }
            }
            .navigationTitle("New tracker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { add() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: mode) { _, _ in
                // Starting a different kind of tracker: clear the previous
                // mode's suggestion so its name/icon/color don't linger.
                name = ""
                iconName = "leaf.fill"
                colorName = "teal"
            }
            .sheet(isPresented: $showingPaywall) { MomentumPaywallView() }
        }
    }

    private var selectedTint: Color {
        TrackerPalette.color(named: colorName)
    }

    private func add() {
        let count = (try? context.fetchCount(FetchDescriptor<Tracker>())) ?? 0
        let tracker = Tracker(
            name: name.trimmingCharacters(in: .whitespaces),
            iconName: iconName,
            colorName: colorName,
            mode: mode,
            lastOccurrence: lastOccurrence,
            sortOrder: count
        )
        context.insert(tracker)
        tracker.whyText = whyText.trimmingCharacters(in: .whitespacesAndNewlines)
        if mode == .build {
            tracker.weeklyTarget = weeklyTarget
            backfillCheckIns(for: tracker)
        }
        WidgetCenter.shared.reloadAllTimelines()
        ReminderScheduler.reschedule(context: context)
        dismiss()
    }

    /// A backdated build tracker claims an existing streak: credit every day
    /// from the start date through yesterday, and leave today for the button.
    private func backfillCheckIns(for tracker: Tracker) {
        let calendar = Calendar.current
        var day = calendar.startOfDay(for: lastOccurrence)
        let today = calendar.startOfDay(for: .now)
        var added = 0
        while day < today, added < 366 {
            tracker.checkIns.append(CheckIn(day: day))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
            added += 1
        }
    }
}
