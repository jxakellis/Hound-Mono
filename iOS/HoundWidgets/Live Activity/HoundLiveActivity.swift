//
//  HoundLiveActivity.swift
//  HoundWidgets
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(WidgetKit)
import ActivityKit
import SwiftUI
import UIKit
import WidgetKit

// Helper to force zero-padded HH:mm:ss for the full Live Activity.
private func paddedElapsed(from start: Date, now: Date = .now) -> String {
    let total = max(0, Int(now.timeIntervalSince(start)))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    return String(format: "%02d:%02d:%02d", h, m, s)
}

@available(iOS 16.1, *)
struct HoundLiveActivityLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HoundLiveActivityAttributes.self) { context in
            // ===== Lock Screen / Notification content (full Live Activity) =====
            HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
                // LEFT: title + start time
                VStack(alignment: .leading, spacing: Constant.Constraint.Spacing.contentTightIntraVert) {
                    Text(context.attributes.logName)
                        .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                        .foregroundColor(.white)
                    Text(context.state.startDate, style: .time)
                        .font(Font(Constant.Visual.Font.primaryRegularLabel))
                        .foregroundColor(.white)
                }

                Spacer(minLength: Constant.Constraint.Spacing.contentIntraHori)

                // RIGHT: padded duration + stop circle (snug, right-aligned)
                HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                    TimelineView(.periodic(from: context.state.startDate, by: 1)) { t in
                        Text(paddedElapsed(from: context.state.startDate, now: t.date))
                            .monospacedDigit()
                            .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            // Reserve width for "00:00:00" so it never shifts.
                            .frame(minWidth: 88, alignment: .trailing)
                    }

                    Link(destination: Constant.Link.stopLiveActivity) {
                        Image(systemName: "stop.circle")
                            .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                            .foregroundColor(.white)
                    }
                    .accessibilityLabel("Stop")
                }
                .frame(alignment: .trailing)
            }
            .padding()
            .modifier(ActivityStylingModifier())
        } dynamicIsland: { context in
            // ===== Dynamic Island =====
            DynamicIsland {
                // Expanded region: keep standard .timer (no forced padding),
                // still hugs RHS next to stop.circle.
                DynamicIslandExpandedRegion(.center) {
                    HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
                        VStack(alignment: .leading, spacing: Constant.Constraint.Spacing.contentTightIntraVert) {
                            Text(context.attributes.logName)
                                .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                                .foregroundColor(.white)
                            Text(context.state.startDate, style: .time)
                                .font(Font(Constant.Visual.Font.primaryRegularLabel))
                                .foregroundColor(.white)
                        }

                        Spacer(minLength: Constant.Constraint.Spacing.contentIntraHori)

                        HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                            Text(context.state.startDate, style: .timer)
                                .monospacedDigit()
                                .font(Font(Constant.Visual.Font.emphasizedPrimaryRegularLabel))
                                .foregroundColor(.white)
                                .lineLimit(1)

                            Link(destination: Constant.Link.stopLiveActivity) {
                                Image(systemName: "stop.circle")
                                    .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                                    .foregroundColor(.white)
                            }
                            .accessibilityLabel("Stop")
                        }
                        .frame(alignment: .trailing)
                    }
                    .padding(.horizontal, Constant.Constraint.Spacing.contentIntraHori)
                }
            } compactLeading: {
                Text("🐾").foregroundColor(.white)
            } compactTrailing: {
                // Compact should be standard .timer (unpadded), monospaced to reduce jitter.
                Text(context.state.startDate, style: .timer)
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .lineLimit(1)
            } minimal: {
                Text("🐾").foregroundColor(.white)
            }
        }
    }
}

/// Wrap iOS 16.2+ Live Activity styling so 16.1 still compiles.
private struct ActivityStylingModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.2, *) {
            content
                .activityBackgroundTint(Color(UIColor.systemBlue))
                .activitySystemActionForegroundColor(.white)
        } else {
            content
        }
    }
}
#endif
