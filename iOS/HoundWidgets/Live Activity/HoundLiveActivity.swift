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
            LiveActivityRow(
                logName: context.attributes.logName,
                startDate: context.state.startDate,
                timerFont: Constant.Visual.Font.secondaryHeaderLabel,
                timerWidth: ConstantLocal.primaryTimerWidth
            )
            // Taps anywhere (except the Stop link) open the Live Activity
            .widgetURL(Constant.Link.openLiveActivity)
            .padding()
            .modifier(ActivityStylingModifier())
        } dynamicIsland: { context in
            // ===== Dynamic Island =====
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    LiveActivityRow(
                        logName: context.attributes.logName,
                        startDate: context.state.startDate,
                        timerFont: Constant.Visual.Font.emphasizedPrimaryRegularLabel,
                        timerWidth: ConstantLocal.emphasizedTimerWidth
                    )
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
            // Same behavior in the Island: background opens Live Activity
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
    static let pawFallbackSymbolName = "pawprint.fill"
    static let primaryPawDimension: CGFloat = Constant.Visual.Font.primaryHeaderLabel.pointSize
    static let compactPawDimension: CGFloat = Constant.Visual.Font.primaryRegularLabel.pointSize
    static let timerMeasurementString = "00:00:00"
    static let primaryTimerWidth: CGFloat = calculateTimerWidth(font: Constant.Visual.Font.secondaryHeaderLabel)
    static let emphasizedTimerWidth: CGFloat = calculateTimerWidth(font: Constant.Visual.Font.emphasizedPrimaryRegularLabel)
    static let widgetBundle: Bundle = Bundle(for: LiveActivityBundleMarker.self)

    private static func calculateTimerWidth(font: UIFont) -> CGFloat {
        let measurement = timerMeasurementString as NSString
        let width = measurement.size(withAttributes: [.font: font]).width
        return ceil(width)
    }
}

@available(iOS 16.2, *)
private final class LiveActivityBundleMarker: NSObject {}

@available(iOS 16.2, *)
private struct LiveActivityPawView: View {
    private let dimension: CGFloat

    init(dimension: CGFloat = ConstantLocal.primaryPawDimension) {
        self.dimension = dimension
    }

    var body: some View {
        pawView
            .frame(width: dimension, height: dimension)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var pawView: some View {
        if let uiImage = pawUIImage {
            Image(uiImage: uiImage)
                .renderingMode(.original)
                .resizable()
                .aspectRatio(contentMode: .fit)
        }
        else {
            Image(systemName: ConstantLocal.pawFallbackSymbolName)
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .foregroundColor(.white)
        }
    }

    private var pawUIImage: UIImage? {
        UIImage(
            named: ConstantLocal.pawImageName,
            in: ConstantLocal.widgetBundle,
            with: nil
        )
        ?? UIImage(named: ConstantLocal.pawImageName)
    }
}

@available(iOS 16.2, *)
private struct LiveActivityDurationView: View {
    let startDate: Date
    let font: UIFont
    let width: CGFloat

    var body: some View {
        Text(startDate, style: .timer)
            .monospacedDigit()
            .font(Font(font))
            .foregroundColor(.white)
            .lineLimit(1)
            .multilineTextAlignment(.trailing)
            .frame(width: width, alignment: .trailing)
            .contentTransition(.numericText())
    }
}

@available(iOS 16.2, *)
private struct LiveActivityStopLink: View {
    var body: some View {
        Link(destination: Constant.Link.stopLiveActivity) {
            Image(systemName: "stop.circle")
                .font(Font(Constant.Visual.Font.primaryHeaderLabel))
                .foregroundColor(.white)
        }
        .accessibilityLabel("Stop")
        .buttonStyle(.plain) // ensure no default gray button styling
    }
}

@available(iOS 16.2, *)
private struct LiveActivityRow: View {
    let logName: String
    let startDate: Date
    let timerFont: UIFont
    let timerWidth: CGFloat

    var body: some View {
        HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {

            // Leading tappable area (routes to parent .widgetURL)
            HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
                LiveActivityPawView()

                VStack(alignment: .leading, spacing: Constant.Constraint.Spacing.contentTightIntraVert) {
                    Text(logName)
                        .font(Font(Constant.Visual.Font.secondaryHeaderLabel))
                        .foregroundColor(.white)
                    Text(startDate, style: .time)
                        .font(Font(Constant.Visual.Font.primaryRegularLabel))
                        .foregroundColor(.white)
                }

                Spacer(minLength: Constant.Constraint.Spacing.contentIntraHori)

                LiveActivityDurationView(
                    startDate: startDate,
                    font: timerFont,
                    width: timerWidth
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle()) // ensure empty gaps route to the parent .widgetURL
            .accessibilityAddTraits(.isButton)

            // Stop keeps its own deep link; it overrides the container .widgetURL.
            LiveActivityStopLink()
        }
    }
}
#endif
