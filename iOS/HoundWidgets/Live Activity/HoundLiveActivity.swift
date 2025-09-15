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
struct HoundLiveActivity: Widget {
    // TODO when the widget is clicked, it should open the create log page with the live activity active. when the stop button is clicked, it open the create log page but also stops the activity (if the create log page is already opened for these two cases, then it doesnt need to open it, simply fill info, otherwise needs to open it and fill info)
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

                // RIGHT: auto-updating duration + stop circle (timer's RIGHT edge hugs the icon)
                // TODO the text should be trailing aligned and be "Constant.Constraint.Spacing.contentIntraHori" from the stop.circle (so from left to right it should be leading edge -> HoundPaw -> VStack of name/start date -> spacing that fills the gap -> duration -> stop circle (each -> represents Constant.Constraint.Spacing.contentIntraHori worth of horizontal space)
                
                // TODO the hound paw should be on the LHS / leading edge of the ActivityConfiguration
                HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                    ZStack(alignment: .trailing) {
                        // Reserve width for HH:mm:ss so the right edge stays fixed.
                        Text("00:00:00")
                            .monospacedDigit()
                            .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                            .hidden()

                        Text(context.state.startDate, style: .timer)
                            .monospacedDigit()
                            .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .contentTransition(.numericText())
                    }

                    Link(destination: Constant.Link.stopLiveActivity) {
                        Image(systemName: "stop.circle")
                            .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                            .foregroundColor(.white)
                    }
                    .accessibilityLabel("Stop")
                }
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

                        // Same hugging behavior in expanded island
                        HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                            ZStack(alignment: .trailing) {
                                Text("00:00:00")
                                    .monospacedDigit()
                                    .font(Font(Constant.Visual.Font.emphasizedPrimaryRegularLabel))
                                    .hidden()

                                Text(context.state.startDate, style: .timer)
                                    .monospacedDigit()
                                    .font(Font(Constant.Visual.Font.emphasizedPrimaryRegularLabel))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .contentTransition(.numericText())
                            }

                            Link(destination: Constant.Link.stopLiveActivity) {
                                Image(systemName: "stop.circle")
                                    .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                                    .foregroundColor(.white)
                            }
                            .accessibilityLabel("Stop")
                        }
                    }
                    .padding(.horizontal, Constant.Constraint.Spacing.contentIntraHori)
                }
            } compactLeading: {
                Text("🐾").foregroundColor(.white)
            } compactTrailing: {
                // Compact: standard timer (unpadded), monospaced to reduce jitter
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
    // TODO get rid of this 16.2 code and just force it for all versions. this means either somehow force background tint for 16.1 (if possible) or drop support for 16.1 and all live activities require 16.2+.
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
