import SwiftUI

enum TrackerPalette: String, CaseIterable, Identifiable {
    case teal, mint, blue, indigo, purple, pink, red, orange, yellow, green

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .teal: .teal
        case .mint: .mint
        case .blue: .blue
        case .indigo: .indigo
        case .purple: .purple
        case .pink: .pink
        case .red: .red
        case .orange: .orange
        case .yellow: .yellow
        case .green: .green
        }
    }

    static func color(named name: String) -> Color {
        TrackerPalette(rawValue: name)?.color ?? .teal
    }
}

struct TrackerSuggestion: Identifiable {
    let name: String
    let icon: String
    let colorName: String
    var id: String { name }

    /// Things to tracker.
    static let breaking: [TrackerSuggestion] = [
        .init(name: "Sugar", icon: "cube.fill", colorName: "pink"),
        .init(name: "Doomscrolling", icon: "iphone", colorName: "indigo"),
        .init(name: "Smoking", icon: "smoke.fill", colorName: "orange"),
        .init(name: "Alcohol", icon: "wineglass.fill", colorName: "purple"),
        .init(name: "Vaping", icon: "cloud.fill", colorName: "blue"),
        .init(name: "Junk food", icon: "fork.knife", colorName: "red"),
        .init(name: "Caffeine", icon: "cup.and.saucer.fill", colorName: "teal"),
        .init(name: "Impulse buying", icon: "bag.fill", colorName: "green"),
        .init(name: "Nail biting", icon: "hand.raised.fill", colorName: "mint"),
        .init(name: "Social media", icon: "bubble.left.and.bubble.right.fill", colorName: "yellow"),
    ]

    /// Things to build.
    static let building: [TrackerSuggestion] = [
        .init(name: "Workout", icon: "figure.run", colorName: "orange"),
        .init(name: "Read", icon: "book.fill", colorName: "blue"),
        .init(name: "Meditate", icon: "brain.head.profile", colorName: "green"),
        .init(name: "Cycle", icon: "bicycle", colorName: "teal"),
        .init(name: "Journal", icon: "pencil.and.outline", colorName: "purple"),
        .init(name: "Drink water", icon: "drop.fill", colorName: "blue"),
        .init(name: "Walk", icon: "figure.walk", colorName: "mint"),
        .init(name: "Study", icon: "graduationcap.fill", colorName: "indigo"),
    ]

    static func suggestions(for mode: TrackerMode) -> [TrackerSuggestion] {
        mode == .`break` ? breaking : building
    }

    static let icons: [String] = [
        "leaf.fill", "cube.fill", "iphone", "smoke.fill", "wineglass.fill", "cloud.fill",
        "fork.knife", "cup.and.saucer.fill", "bag.fill", "hand.raised.fill",
        "bubble.left.and.bubble.right.fill", "gamecontroller.fill", "flame.fill",
        "moon.stars.fill", "heart.fill", "bolt.fill", "dice.fill", "sparkles",
        "figure.run", "figure.walk", "book.fill", "bicycle", "drop.fill",
        "dumbbell.fill", "graduationcap.fill", "brain.head.profile", "pencil.and.outline",
    ]
}
