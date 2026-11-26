//
//  BadgeAnimationView.swift
//  BreakAndBuild
//
//  Created by Zebby Khairah on 15/8/2026.
//
import SwiftUI
import Lottie

/// The animated trophy for one milestone, loaded from `d<days>-a-badge.json`
/// (bundled from `BreakAndBuild/Assets/`). Falls back to an SF Symbol if a
/// milestone has no animation, and holds a still frame under Reduce Motion.
struct BadgeAnimationView: View {
    let days: Int
    var size: CGFloat = 200
    var tint: Color = .accentColor

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func animationName(forDays days: Int) -> String { "d\(days)-a-badge" }

    var body: some View {
        Group {
            if let animation = LottieAnimation.named(Self.animationName(forDays: days)) {
                if reduceMotion {
                    LottieView(animation: animation)
                        .resizable()
                        .paused(at: .progress(0.5))
                } else {
                    LottieView(animation: animation)
                        .resizable()
                        .looping()
                }
            } else {
                Image(systemName: "trophy.fill")
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.22)
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
