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

@available(iOS 16.2, *)
struct HoundLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HoundLiveActivityAttributes.self) { context in
            // ===== Lock Screen / Notification content (full Live Activity) =====
            HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
                LiveActivityPawView()

                // LEFT: title + start time
                VStack(alignment: .leading, spacing: Constant.Constraint.Spacing.contentTightIntraVert) {
                    Text(context.attributes.logName)
                        .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                        .foregroundColor(.white)
                    Text(context.state.startDate, style: .time)
                        .font(Font(Constant.Visual.Font.primaryRegularLabel))
                        .foregroundColor(.white)
                }

                // Flexible gap between left content and the right cluster
                Spacer(minLength: Constant.Constraint.Spacing.contentIntraHori)

                // RIGHT: duration hugs the stop icon; cluster hugs the RHS
                HStack(spacing: Constant.Constraint.Spacing.contentIntraHori) {
                    ZStack(alignment: .trailing) {
                        // Width ruler so the trailing edge stays fixed (HH:mm:ss)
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
                .frame(maxWidth: .infinity, alignment: .trailing) // make the cluster hug the right edge
            }
            .widgetURL(Constant.Link.openLiveActivity)
            .padding()
            .modifier(ActivityStylingModifier())
        } dynamicIsland: { context in
            // ===== Dynamic Island =====
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
                        LiveActivityPawView()

                        VStack(alignment: .leading, spacing: Constant.Constraint.Spacing.contentTightIntraVert) {
                            Text(context.attributes.logName)
                                .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                                .foregroundColor(.white)
                            Text(context.state.startDate, style: .time)
                                .font(Font(Constant.Visual.Font.primaryRegularLabel))
                                .foregroundColor(.white)
                        }

                        // Flexible gap between left content and the right cluster
                        Spacer(minLength: Constant.Constraint.Spacing.contentIntraHori)

                        // RIGHT cluster with fixed trailing timer and stop button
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
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .padding(.horizontal, Constant.Constraint.Spacing.contentIntraHori)
                }
            } compactLeading: {
                LiveActivityPawView(dimension: ConstantLocal.compactPawDimension)
            } compactTrailing: {
                // Compact: standard timer (unpadded), monospaced to reduce jitter
                Text(context.state.startDate, style: .timer)
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .lineLimit(1)
            } minimal: {
                LiveActivityPawView(dimension: ConstantLocal.compactPawDimension)
            }
            .widgetURL(Constant.Link.openLiveActivity)
        }
    }
}

@available(iOS 16.2, *)
private struct ActivityStylingModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .activityBackgroundTint(Color(UIColor.systemBlue))
            .activitySystemActionForegroundColor(.white)
    }
}

@available(iOS 16.2, *)
private enum ConstantLocal {
    static let pawImageName = "whitePaw"
    static let primaryPawDimension: CGFloat = Constant.Visual.Font.primaryHeaderLabel.pointSize
    static let compactPawDimension: CGFloat = Constant.Visual.Font.primaryRegularLabel.pointSize
}

@available(iOS 16.2, *)
private struct LiveActivityPawView: View {
    private let dimension: CGFloat

    init(dimension: CGFloat = ConstantLocal.primaryPawDimension) {
        self.dimension = dimension
    }

    var body: some View {
        pawImage
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: dimension, height: dimension)
            .foregroundColor(.white)
            .accessibilityHidden(true)
    }

    private var pawImage: Image {
        if let uiImage = UIImage(named: ConstantLocal.pawImageName) {
            return Image(uiImage: uiImage).renderingMode(.original)
        }
        return Image(systemName: "pawprint.fill").renderingMode(.template)
    }
}
#endif
