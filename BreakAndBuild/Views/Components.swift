import SwiftUI
import SwiftData
import WidgetKit

struct Chip: View {
    let label: String
    let isSelected: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(isSelected ? tint.opacity(0.22) : Color(.tertiarySystemFill))
                )
                .overlay(
                    Capsule().strokeBorder(isSelected ? tint : .clear, lineWidth: 1.5)
                )
                .foregroundStyle(isSelected ? tint : .primary)
        }
        .buttonStyle(.plain)
    }
}

struct StatTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct InsightRow: View {
    let icon: String
    let tint: Color
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct TrendEntry {
    let value: Double
    let label: String
    let isCurrent: Bool
}

/// Each run/streak as a bar, current one highlighted. Bars that grow are the win.
struct RunTrendView: View {
    let entries: [TrendEntry]
    let tint: Color

    private var maxValue: Double { max(entries.map(\.value).max() ?? 1, 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                VStack(spacing: 6) {
                    Capsule()
                        .fill(entry.isCurrent ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(Color(.systemFill)))
                        .frame(width: 22, height: barHeight(entry.value))
                    Text(entry.label)
                        .font(.caption2.weight(entry.isCurrent ? .semibold : .regular))
                        .monospacedDigit()
                        .foregroundStyle(entry.isCurrent ? tint : .secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func barHeight(_ value: Double) -> CGFloat {
        let minH: CGFloat = 10
        let maxH: CGFloat = 80
        return minH + (maxH - minH) * CGFloat(value / maxValue)
    }
}

/// An abstract porkpie-hat-and-glasses silhouette for the "Breakin' Bad" section —
/// evokes the theme without being a recognizable character likeness. Pure vector so
/// it stays crisp at any size and inherits the surrounding foreground tint.
struct HeisenbergMark: View {
    var body: some View {
        ZStack {
            HatAndLensesShape().fill(.secondary, style: FillStyle(eoFill: true))
            BridgeShape().fill(.secondary)
        }
        .accessibilityHidden(true)
    }
}

private struct HatAndLensesShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let ox = rect.minX + (rect.width - s) / 2
        let oy = rect.minY + (rect.height - s) / 2
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
        func lens(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGRect {
            CGRect(x: ox + (cx - r) * s, y: oy + (cy - r) * s, width: 2 * r * s, height: 2 * r * s)
        }

        var path = Path()
        // Hat: flat-topped short crown with a brim (single closed silhouette).
        path.move(to: p(0.34, 0.18))
        path.addLine(to: p(0.66, 0.18))
        path.addLine(to: p(0.70, 0.40))
        path.addLine(to: p(0.90, 0.43))
        path.addLine(to: p(0.87, 0.50))
        path.addLine(to: p(0.13, 0.50))
        path.addLine(to: p(0.10, 0.43))
        path.addLine(to: p(0.30, 0.40))
        path.closeSubpath()

        // Two lenses as rings (outer + nested inner → hole under even-odd fill).
        path.addEllipse(in: lens(0.33, 0.73, 0.16))
        path.addEllipse(in: lens(0.33, 0.73, 0.085))
        path.addEllipse(in: lens(0.67, 0.73, 0.16))
        path.addEllipse(in: lens(0.67, 0.73, 0.085))
        return path
    }
}

private struct BridgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let ox = rect.minX + (rect.width - s) / 2
        let oy = rect.minY + (rect.height - s) / 2
        let bar = CGRect(x: ox + 0.45 * s, y: oy + 0.685 * s, width: 0.10 * s, height: 0.045 * s)
        return Path(roundedRect: bar, cornerRadius: 0.02 * s)
    }
}

/// The tap target of build mode: one tap logs today's check-in, tap again undoes it.
struct CheckInButton: View {
    let tracker: Tracker

    @Environment(\.modelContext) private var context

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        let done = tracker.isCheckedToday

        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                _ = tracker.toggleCheckInToday()
            }
            WidgetCenter.shared.reloadAllTimelines()
            ReminderScheduler.reschedule(context: context)
        } label: {
            Image(systemName: done ? "checkmark.circle.fill" : "circle.dashed")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(done ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(Color.secondary.opacity(0.6)))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "Checked in today — tap to undo" : "Check in for today")
    }
}
