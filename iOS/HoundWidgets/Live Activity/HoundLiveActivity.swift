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

                // RIGHT: auto-updating duration + stop circle (snug, right-aligned)
                HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                    Text(context.state.startDate, style: .timer)
                        .monospacedDigit()
                        .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .frame(alignment: .trailing)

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
                // Compact: use .timer, monospaced to reduce jitter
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
        }
        else {
            content
        }
    }
}
#endif
