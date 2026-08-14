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
    // Black porkpie hat + frames — but via `.primary` so it flips to white in dark
    // mode instead of vanishing — with crystal-blue lenses as the color pop.
    private let lens = Color(red: 0.29, green: 0.71, blue: 0.90)

    var body: some View {
        ZStack {
            LensInteriorsShape().fill(lens)
            HatAndLensesShape().fill(.primary, style: FillStyle(eoFill: true))
            BridgeShape().fill(.primary)
        }
        .accessibilityHidden(true)
    }
}

/// Solid discs behind the lens rings, so the frames read as tinted glasses.
private struct LensInteriorsShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let ox = rect.minX + (rect.width - s) / 2
        let oy = rect.minY + (rect.height - s) / 2
        func lens(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGRect {
            CGRect(x: ox + (cx - r) * s, y: oy + (cy - r) * s, width: 2 * r * s, height: 2 * r * s)
        }
        var path = Path()
        path.addEllipse(in: lens(0.33, 0.73, 0.10))
        path.addEllipse(in: lens(0.67, 0.73, 0.10))
        return path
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

/// Five stylized "dragon balls" (orange glass spheres with a red star) clustered
/// 2-over-3, for the "Buildin' Good" section — collecting the set as a build metaphor.
/// Intentionally a generic star-ball motif, not official Dragon Ball artwork.
struct DragonBallsMark: View {
    // Normalized ball centers: back row (higher up) drawn first, front row over it.
    private let balls: [CGPoint] = [
        CGPoint(x: 0.36, y: 0.35), CGPoint(x: 0.64, y: 0.35),
        CGPoint(x: 0.22, y: 0.64), CGPoint(x: 0.50, y: 0.64), CGPoint(x: 0.78, y: 0.64),
    ]

    var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height)
            let ox = (size.width - s) / 2
            let oy = (size.height - s) / 2
            let r = 0.17 * s

            let light = Color(red: 1.0, green: 0.82, blue: 0.40)
            let deep = Color(red: 0.93, green: 0.51, blue: 0.05)
            let rim = Color(red: 0.78, green: 0.38, blue: 0.0)
            let starColor = Color(red: 0.85, green: 0.16, blue: 0.13)

            for ball in balls {
                let c = CGPoint(x: ox + ball.x * s, y: oy + ball.y * s)
                let rect = CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)
                let circle = Path(ellipseIn: rect)

                context.fill(circle, with: .radialGradient(
                    Gradient(colors: [light, deep]),
                    center: CGPoint(x: c.x - 0.28 * r, y: c.y - 0.30 * r),
                    startRadius: 0, endRadius: 1.15 * r))
                context.stroke(circle, with: .color(rim.opacity(0.5)), lineWidth: max(0.5, 0.03 * s))
                context.fill(Self.star(center: c, radius: 0.52 * r), with: .color(starColor))

                let highlight = CGRect(x: c.x - 0.58 * r, y: c.y - 0.64 * r, width: 0.42 * r, height: 0.30 * r)
                context.fill(Path(ellipseIn: highlight), with: .color(.white.opacity(0.5)))
            }
        }
        .accessibilityHidden(true)
    }

    private static func star(center: CGPoint, radius: CGFloat, points: Int = 5) -> Path {
        var path = Path()
        let inner = radius * 0.42
        for i in 0..<(points * 2) {
            let rr = i.isMultiple(of: 2) ? radius : inner
            let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / CGFloat(points)
            let pt = CGPoint(x: center.x + rr * CGFloat(cos(Double(angle))),
                             y: center.y + rr * CGFloat(sin(Double(angle))))
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

/// The tap target of build mode: one tap logs today's check-in, tap again undoes it.
struct CheckInButton: View {
    let tracker: Tracker

    @Environment(\.modelContext) private var context

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        let done = tracker.isCheckedToday
        // Build = streak check-in (circle); break = daily "still standing" win (seal).
        let isBuild = tracker.mode == .build
        let onIcon = isBuild ? "checkmark.circle.fill" : "checkmark.seal.fill"
        let offIcon = isBuild ? "circle.dashed" : "checkmark.seal"

        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                _ = tracker.toggleCheckInToday()
            }
            tracker.reconcileGrace()
            WidgetCenter.shared.reloadAllTimelines()
            ReminderScheduler.reschedule(context: context)
        } label: {
            Image(systemName: done ? onIcon : offIcon)
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(done ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(Color.secondary.opacity(0.6)))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "Recorded today — tap to undo"
                                 : (isBuild ? "Check in for today" : "Bank today's win"))
    }
}
