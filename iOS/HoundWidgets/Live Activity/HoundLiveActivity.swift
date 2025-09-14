//
//  HoundLiveActivity.swift
//  HoundWidgets
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(WidgetKit) && !canImport(UIKit)
import ActivityKit
import SwiftUI
import WidgetKit

private let stopLiveActivityURL = URL(string: "hound://live-activity/stop")! // swiftlint:disable:this force_unwrapping

@available(iOS 16.1, *)
struct HoundLiveActivityLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HoundLiveActivityAttributes.self) { context in
            HStack {
                VStack(alignment: .leading) {
                    Text(context.attributes.logActionTypeName)
                        .font(.headline)
                    Text(context.state.startDate, style: .time)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(timerInterval: context.state.startDate...Date(), countsDown: false)
                    .monospacedDigit()
                    .font(.title)
                    .foregroundColor(.red)
                Link(destination: stopLiveActivityURL) {
                    Image(systemName: "stop.fill")
                        .foregroundColor(.red)
                }
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(context.attributes.logActionTypeName)
                            Text(context.state.startDate, style: .time)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(timerInterval: context.state.startDate...Date(), countsDown: false)
                            .monospacedDigit()
                    }
                }
            } compactLeading: {
                Text("🐾")
            } compactTrailing: {
                Text(timerInterval: context.state.startDate...Date(), countsDown: false)
                    .monospacedDigit()
            } minimal: {
                Text("🐾")
            }
        }
    }
}
#endif
