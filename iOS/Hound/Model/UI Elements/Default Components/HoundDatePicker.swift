//
//  HoundDatePicker.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundDatePicker: UIDatePicker, HoundUIProtocol {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - Main

    init(huggingPriority: Float = UILayoutPriority.defaultLow.rawValue, compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue) {
        super.init(frame: .zero)
        configureLayoutPriorities(
            huggingPriority: huggingPriority,
            compressionResistancePriority: compressionResistancePriority
        )
        applyDefaultSetup()
    }

    init() {
        super.init(frame: .zero)
        let priority = UILayoutPriority.defaultLow.rawValue
        configureLayoutPriorities(
            huggingPriority: priority,
            compressionResistancePriority: priority
        )
        applyDefaultSetup()
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        applyDefaultSetup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
    }

    // MARK: - Functions

    private func configureLayoutPriorities(huggingPriority: Float, compressionResistancePriority: Float) {
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .vertical)
    }

    private func applyDefaultSetup() {
        contentMode = .scaleToFill
        contentHorizontalAlignment = .center
        contentVerticalAlignment = .center
        translatesAutoresizingMaskIntoConstraints = false
        timeZone = UserConfiguration.timeZone
        let baseLocale = Locale.autoupdatingCurrent
        locale = Locale(identifier: UserConfiguration.is24HourTime ? baseLocale.identifier + "-u-hc-h23" : baseLocale.identifier + "-u-hc-h12")

        HoundSizeDebugView.install(on: self)
    }
}

extension HoundDatePicker {
    private struct PrewarmConfiguration: Hashable {
        let style: UIDatePickerStyle
        let mode: UIDatePicker.Mode

        func apply(to picker: HoundDatePicker) {
            picker.preferredDatePickerStyle = style
            picker.datePickerMode = mode
        }
    }

    private enum PrewarmConstant {
        static var hasScheduledPrewarm = false
        static var cachedPickers: [PrewarmConfiguration: [HoundDatePicker]] = [:]
        static var configurationsInFlight: Set<PrewarmConfiguration> = []
        static let cacheTargetCountPerConfiguration = 4
        static let prewarmBounds = CGRect(origin: .zero, size: CGSize(width: 320.0, height: 216.0))
        static let prewarmQueue = DispatchQueue(label: "com.hound.datepicker.prewarm", qos: .userInitiated)
        static let configurations: [PrewarmConfiguration] = [
            PrewarmConfiguration(style: .automatic, mode: .dateAndTime),
            PrewarmConfiguration(style: .automatic, mode: .date),
            PrewarmConfiguration(style: .automatic, mode: .time),
            PrewarmConfiguration(style: .automatic, mode: .countDownTimer),
            PrewarmConfiguration(style: .wheels, mode: .dateAndTime),
            PrewarmConfiguration(style: .wheels, mode: .date),
            PrewarmConfiguration(style: .wheels, mode: .time),
            PrewarmConfiguration(style: .wheels, mode: .countDownTimer),
            PrewarmConfiguration(style: .compact, mode: .time)
        ]
    }

    /// Prewarm frequently used date picker configurations so the first on-screen presentation does not stutter.
    static func prewarmForLaunchIfNeeded() {
        guard PrewarmConstant.hasScheduledPrewarm == false else { return }
        PrewarmConstant.hasScheduledPrewarm = true
        scheduleTopUps(for: PrewarmConstant.configurations)
    }

    private static func scheduleTopUps(for configurations: [PrewarmConfiguration]) {
        if Thread.isMainThread {
            configurations.forEach { scheduleTopUpIfNeeded(for: $0) }
        }
        else {
            DispatchQueue.main.async {
                scheduleTopUps(for: configurations)
            }
        }
    }

    private static func scheduleTopUpIfNeeded(for configuration: PrewarmConfiguration) {
        if Thread.isMainThread == false {
            DispatchQueue.main.async {
                scheduleTopUpIfNeeded(for: configuration)
            }
            return
        }

        let cachedCount = PrewarmConstant.cachedPickers[configuration]?.count ?? 0
        guard cachedCount < PrewarmConstant.cacheTargetCountPerConfiguration else { return }
        guard PrewarmConstant.configurationsInFlight.contains(configuration) == false else { return }
        PrewarmConstant.configurationsInFlight.insert(configuration)

        PrewarmConstant.prewarmQueue.async {
            topUpCache(for: configuration)
        }
    }

    private static func topUpCache(for configuration: PrewarmConfiguration) {
        let executeTopUp = {
            guard Thread.isMainThread else {
                DispatchQueue.main.async {
                    topUpCache(for: configuration)
                }
                return
            }

            var cached = PrewarmConstant.cachedPickers[configuration] ?? []
            let remainingCount = max(0, PrewarmConstant.cacheTargetCountPerConfiguration - cached.count)
            guard remainingCount > 0 else {
                PrewarmConstant.cachedPickers[configuration] = cached
                PrewarmConstant.configurationsInFlight.remove(configuration)
                return
            }

            let containerView = UIView(frame: PrewarmConstant.prewarmBounds)
            containerView.isHidden = true

            for _ in 0..<remainingCount {
                let picker = HoundDatePicker()
                configuration.apply(to: picker)
                picker.frame = PrewarmConstant.prewarmBounds
                containerView.addSubview(picker)
                picker.layoutIfNeeded()
                picker.removeFromSuperview()
                picker.isHidden = true
                cached.append(picker)
            }

            PrewarmConstant.cachedPickers[configuration] = cached
            PrewarmConstant.configurationsInFlight.remove(configuration)
        }

        executeTopUp()
    }

    /// Returns a date picker that prefers using prewarmed caches when available.
    static func makePrewarmedPicker(
        style: UIDatePickerStyle = .automatic,
        mode: UIDatePicker.Mode = .dateAndTime,
        huggingPriority: Float = UILayoutPriority.defaultLow.rawValue,
        compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue
    ) -> HoundDatePicker {
        let configuration = PrewarmConfiguration(style: style, mode: mode)

        guard Thread.isMainThread else {
            let picker = HoundDatePicker(
                huggingPriority: huggingPriority,
                compressionResistancePriority: compressionResistancePriority
            )
            configuration.apply(to: picker)
            scheduleTopUpIfNeeded(for: configuration)
            return picker
        }

        var cachedPickers = PrewarmConstant.cachedPickers[configuration] ?? []
        let picker: HoundDatePicker
        if let cachedPicker = cachedPickers.popLast() {
            picker = cachedPicker
        }
        else {
            picker = HoundDatePicker(
                huggingPriority: huggingPriority,
                compressionResistancePriority: compressionResistancePriority
            )
        }
        PrewarmConstant.cachedPickers[configuration] = cachedPickers
        scheduleTopUpIfNeeded(for: configuration)

        picker.configureLayoutPriorities(
            huggingPriority: huggingPriority,
            compressionResistancePriority: compressionResistancePriority
        )
        configuration.apply(to: picker)
        picker.isHidden = false

        return picker
    }
}
