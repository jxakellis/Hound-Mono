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
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    LiveActivityIslandRow(
                        logName: context.attributes.logName,
                        startDate: context.state.startDate
                    )
                    .padding(.horizontal, Constant.Constraint.Spacing.contentIntraHori)
                }
            } compactLeading: {
                LiveActivityIslandLogNameView(
                    logName: context.attributes.logName,
                    font: ConstantLocal.islandCompactLogNameFont
                )
                .frame(maxWidth: .infinity, alignment: .leading)
            } compactTrailing: {
                LiveActivityDurationView(
                    startDate: context.state.startDate,
                    font: ConstantLocal.islandCompactTimerFont,
                    width: ConstantLocal.islandCompactTimerWidth
                )
            } minimal: {
                LiveActivityDurationView(
                    startDate: context.state.startDate,
                    font: ConstantLocal.islandMinimalTimerFont
                )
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
    static let pawImageName = "downscaledWhitePaw"
    static let pawFallbackSymbolName = "pawprint.fill"

    // HIG minimal/compact height: ~36.67 pt (exact @3x = 110 px).
    static let minimalCompactPawSide: CGFloat = 36.67

    static let primaryPawDimension: CGFloat = minimalCompactPawSide

    static let islandExpandedLogNameFont = Constant.Visual.Font.emphasizedSecondaryHeaderLabel
    static let islandCompactLogNameFont = Constant.Visual.Font.emphasizedTertiaryRegularLabel

    static let timerMeasurementString = "00:00:00"
    static let primaryTimerWidth: CGFloat = calculateTimerWidth(font: Constant.Visual.Font.secondaryHeaderLabel)
    static let emphasizedTimerWidth: CGFloat = calculateTimerWidth(font: Constant.Visual.Font.emphasizedPrimaryRegularLabel)
    static let islandCompactTimerFont = Constant.Visual.Font.emphasizedSecondaryRegularLabel
    static let islandCompactTimerWidth: CGFloat = calculateTimerWidth(font: islandCompactTimerFont)
    static let islandMinimalTimerFont = Constant.Visual.Font.emphasizedTertiaryRegularLabel

    // Use a marker class to reliably resolve the widget extension bundle.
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
            .allowsHitTesting(false) // ensure taps fall through to container .widgetURL
    }

    @ViewBuilder
    private var pawView: some View {
        if let uiImage = pawUIImage {
            Image(uiImage: uiImage)
                .renderingMode(.template)            // use template so we can tint
                .resizable()
                .aspectRatio(contentMode: .fit)
                .foregroundColor(.white)             // consistent white in all modes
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
        // Prefer the widget extension’s bundle; fall back to the app bundle if duplicated.
        UIImage(named: ConstantLocal.pawImageName, in: ConstantLocal.widgetBundle, with: nil)
        ?? UIImage(named: ConstantLocal.pawImageName)
    }
}

@available(iOS 16.2, *)
private struct LiveActivityIslandLogNameView: View {
    let logName: String
    let font: UIFont

    init(logName: String, font: UIFont = ConstantLocal.islandExpandedLogNameFont) {
        self.logName = logName
        self.font = font
    }

    var body: some View {
        Text(logName)
            .font(Font(font))
            .foregroundColor(.white)
            .lineLimit(1)
            .truncationMode(.tail)
    }
}

@available(iOS 16.2, *)
private struct LiveActivityDurationView: View {
    let startDate: Date
    let font: UIFont
    let width: CGFloat?

    init(startDate: Date, font: UIFont, width: CGFloat? = nil) {
        self.startDate = startDate
        self.font = font
        self.width = width
    }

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
private struct LiveActivityIslandRow: View {
    let logName: String
    let startDate: Date

    var body: some View {
        HStack(alignment: .center, spacing: Constant.Constraint.Spacing.contentIntraHori) {
            LiveActivityIslandLogNameView(logName: logName)
                .frame(maxWidth: .infinity, alignment: .leading)

            LiveActivityDurationView(
                startDate: startDate,
                font: Constant.Visual.Font.emphasizedPrimaryRegularLabel,
                width: ConstantLocal.emphasizedTimerWidth
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityAddTraits(.isButton)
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
                LiveActivityPawView(dimension: ConstantLocal.primaryPawDimension)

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
