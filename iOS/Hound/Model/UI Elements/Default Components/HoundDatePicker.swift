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
        static let cacheTargetCountPerConfiguration = 3
        static let prewarmBounds = CGRect(origin: .zero, size: CGSize(width: 320.0, height: 216.0))
        static let prewarmStateQueue = DispatchQueue(label: "com.hound.datepicker.prewarm.state", qos: .userInitiated)
        static let prewarmWorkQueue = DispatchQueue(label: "com.hound.datepicker.prewarm.work", qos: .userInitiated)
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
        PrewarmConstant.prewarmStateQueue.async {
            guard PrewarmConstant.hasScheduledPrewarm == false else { return }
            PrewarmConstant.hasScheduledPrewarm = true
            scheduleTopUpsLocked(for: PrewarmConstant.configurations)
        }
    }
    
    private static func scheduleTopUps(for configurations: [PrewarmConfiguration]) {
        PrewarmConstant.prewarmStateQueue.async {
            scheduleTopUpsLocked(for: configurations)
        }
    }
    
    private static func scheduleTopUpsLocked(for configurations: [PrewarmConfiguration]) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))
        configurations.forEach { scheduleTopUpIfNeededLocked(for: $0) }
    }
    
    private static func scheduleTopUpIfNeeded(for configuration: PrewarmConfiguration) {
        PrewarmConstant.prewarmStateQueue.async {
            scheduleTopUpIfNeededLocked(for: configuration)
        }
    }
    
    private static func scheduleTopUpIfNeededLocked(for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))
        
        let cachedCount = PrewarmConstant.cachedPickers[configuration]?.count ?? 0
        guard cachedCount < PrewarmConstant.cacheTargetCountPerConfiguration else { return }
        guard PrewarmConstant.configurationsInFlight.contains(configuration) == false else { return }
        let remainingCount = PrewarmConstant.cacheTargetCountPerConfiguration - cachedCount
        PrewarmConstant.configurationsInFlight.insert(configuration)
        
        enqueueTopUp(for: configuration, remainingCount: remainingCount)
    }
    
    private static func enqueueTopUp(for configuration: PrewarmConfiguration, remainingCount: Int) {
        PrewarmConstant.prewarmWorkQueue.async {
            let pickersToCache = createPickers(for: configuration, num: remainingCount)
            
            PrewarmConstant.prewarmStateQueue.async {
                var cached = PrewarmConstant.cachedPickers[configuration] ?? []
                cached.append(contentsOf: pickersToCache)
                PrewarmConstant.cachedPickers[configuration] = cached
                PrewarmConstant.configurationsInFlight.remove(configuration)
                scheduleTopUpIfNeededLocked(for: configuration)
            }
        }
    }
    
    private static func createPickers(for configuration: PrewarmConfiguration, num: Int) -> [HoundDatePicker] {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmWorkQueue))
        dispatchPrecondition(condition: .notOnQueue(.main))

        guard num > 0 else { return [] }

        return DispatchQueue.main.sync {
            createPickersOnMainQueue(for: configuration, num: num)
        }
    }

    private static func createPickersOnMainQueue(for configuration: PrewarmConfiguration, num: Int) -> [HoundDatePicker] {
        dispatchPrecondition(condition: .onQueue(.main))

        var newPickers: [HoundDatePicker] = []
        newPickers.reserveCapacity(num)

//        let containerView = UIView(frame: PrewarmConstant.prewarmBounds)
//        containerView.isHidden = true

        for _ in 0..<num {
            let picker = HoundDatePicker()
            configuration.apply(to: picker)
//            picker.frame = PrewarmConstant.prewarmBounds
//            containerView.addSubview(picker)
//            picker.layoutIfNeeded()
//            picker.removeFromSuperview()
            picker.isHidden = true
            newPickers.append(picker)
        }

        return newPickers
    }
    
    /// Returns a date picker that prefers using prewarmed caches when available.
    @MainActor
    static func makePrewarmedPicker(
        style: UIDatePickerStyle = .automatic,
        mode: UIDatePicker.Mode = .dateAndTime,
        huggingPriority: Float = UILayoutPriority.defaultLow.rawValue,
        compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue
    ) -> HoundDatePicker {
        let configuration = PrewarmConfiguration(style: style, mode: mode)
        
        func takeCachedPicker(for configuration: PrewarmConfiguration) -> HoundDatePicker? {
            dispatchPrecondition(condition: .onQueue(.main))
            var cachedPicker: HoundDatePicker?
            PrewarmConstant.prewarmStateQueue.sync {
                guard var cached = PrewarmConstant.cachedPickers[configuration], cached.isEmpty == false else { return }
                cachedPicker = cached.removeLast()
                PrewarmConstant.cachedPickers[configuration] = cached
            }
            
            return cachedPicker
        }
        
        let picker: HoundDatePicker
        if let cachedPicker = takeCachedPicker(for: configuration) {
            picker = cachedPicker
        }
        else {
            picker = HoundDatePicker(
                huggingPriority: huggingPriority,
                compressionResistancePriority: compressionResistancePriority
            )
        }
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
