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
import WidgetKit
import UIKit

@available(iOS 16.1, *)
struct HoundLiveActivityLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HoundLiveActivityAttributes.self) { context in
            HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
                VStack(alignment: .leading, spacing: Constant.Constraint.Spacing.contentTightIntraVert) {
                    Text(context.attributes.logName)
                        .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                        .foregroundColor(.white)
                    Text(context.state.startDate, style: .time)
                        .font(Font(Constant.Visual.Font.primaryRegularLabel))
                        .foregroundColor(.white)
                }
                Spacer()
                HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                    Text(context.state.startDate, style: .timer)
                        .monospacedDigit()
                        .font(Font(Constant.Visual.Font.emphasizedPrimaryRegularLabel))
                        .foregroundColor(.white)
                    Link(destination: Constant.Link.stopLiveActivity) {
                        Image(systemName: "stop.circle")
                            .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding()
            .activityBackgroundTint(Color(UIColor.systemBlue))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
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
                        Spacer()
                        HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                            Text(context.state.startDate, style: .timer)
                                .monospacedDigit()
                                .font(Font(Constant.Visual.Font.emphasizedPrimaryRegularLabel))
                                .foregroundColor(.white)
                            Link(destination: Constant.Link.stopLiveActivity) {
                                Image(systemName: "stop.circle")
                                    .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                                    .foregroundColor(.white)
                            }
                        }
                    }
                }
            } compactLeading: {
                Text("🐾")
                    .foregroundColor(.white)
            } compactTrailing: {
                Text(context.state.startDate, style: .timer)
                    .monospacedDigit()
                    .foregroundColor(.white)
            } minimal: {
                Text("🐾")
                    .foregroundColor(.white)
            }
        }
    }
}
#endif

