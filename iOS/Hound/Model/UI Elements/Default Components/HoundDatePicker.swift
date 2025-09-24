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

    private struct PrewarmCompletion {
        let queue: DispatchQueue
        let handler: (_ didPrewarm: Bool) -> Void

        func resolve(didPrewarm: Bool) {
            queue.async {
                handler(didPrewarm)
            }
        }
    }

    private enum PrewarmConstant {
        static var cachedPickers: [PrewarmConfiguration: [HoundDatePicker]] = [:]
        static var pendingCreationCounts: [PrewarmConfiguration: Int] = [:]
        static var pendingCompletions: [PrewarmCompletion] = []
        static var isProcessingTopUps = false
        static let cacheTargetCountPerConfiguration = 3
        static let creationSpacing: TimeInterval = 0.05
        static let prewarmStateQueue = DispatchQueue(label: "com.hound.datepicker.prewarm.state", qos: .userInitiated)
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
    /// - Parameters:
    ///   - completionQueue: The queue that should be used when invoking the completion handler.
    ///   - completion: Invoked once the cache has reached the desired warm state or immediately when no work is needed.
    /// - Returns: `true` when prewarming work is required and the completion handler will be invoked asynchronously.
    @discardableResult
    static func prewarmIfNeeded(
        completionQueue: DispatchQueue = .main,
        completion: @escaping (_ didPrewarm: Bool) -> Void
    ) -> Bool {
        var requiresPrewarm = false

        PrewarmConstant.prewarmStateQueue.sync {
            let needsPrewarm = workIsInFlightLocked() || PrewarmConstant.configurations.contains(where: configurationNeedsTopUpLocked)

            guard needsPrewarm else { return }

            requiresPrewarm = true

            let pendingCompletion = PrewarmCompletion(queue: completionQueue, handler: completion)
            PrewarmConstant.pendingCompletions.append(pendingCompletion)

            PrewarmConstant.configurations.forEach { ensureTopUpLocked(for: $0) }

            startProcessingLocked()
        }

        guard requiresPrewarm else {
            completionQueue.async {
                completion(false)
            }
            return false
        }

        return true
    }

    private static func scheduleTopUp(for configuration: PrewarmConfiguration) {
        PrewarmConstant.prewarmStateQueue.async {
            ensureTopUpLocked(for: configuration)
            startProcessingLocked()
        }
    }

    private static func workIsInFlightLocked() -> Bool {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))
        let hasPendingCreations = PrewarmConstant.pendingCreationCounts.values.contains(where: { $0 > 0 })
        return PrewarmConstant.isProcessingTopUps || hasPendingCreations
    }

    private static func configurationNeedsTopUpLocked(_ configuration: PrewarmConfiguration) -> Bool {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))
        let cachedCount = PrewarmConstant.cachedPickers[configuration]?.count ?? 0
        let pendingCount = PrewarmConstant.pendingCreationCounts[configuration] ?? 0
        return cachedCount + pendingCount < PrewarmConstant.cacheTargetCountPerConfiguration
    }

    private static func ensureTopUpLocked(for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard configurationNeedsTopUpLocked(configuration) else { return }

        let cachedCount = PrewarmConstant.cachedPickers[configuration]?.count ?? 0
        let pendingCount = PrewarmConstant.pendingCreationCounts[configuration] ?? 0
        let totalCount = cachedCount + pendingCount
        let missingCount = PrewarmConstant.cacheTargetCountPerConfiguration - totalCount

        PrewarmConstant.pendingCreationCounts[configuration] = pendingCount + missingCount
    }

    private static func startProcessingLocked() {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard PrewarmConstant.isProcessingTopUps == false else { return }
        guard let configuration = nextConfigurationNeedingCreationLocked() else { return }

        PrewarmConstant.isProcessingTopUps = true
        scheduleCreationLocked(for: configuration)
    }

    private static func nextConfigurationNeedingCreationLocked() -> PrewarmConfiguration? {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        return PrewarmConstant.pendingCreationCounts.first(where: { $0.value > 0 })?.key
    }

    private static func scheduleCreationLocked(for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        DispatchQueue.main.asyncAfter(deadline: .now() + PrewarmConstant.creationSpacing) {
            let picker = createPickerForCaching(for: configuration)

            PrewarmConstant.prewarmStateQueue.async {
                appendToCacheLocked(picker, for: configuration)
                decrementPendingCountLocked(for: configuration)
                continueProcessingLocked()
            }
        }
    }

    private static func appendToCacheLocked(_ picker: HoundDatePicker, for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        var cached = PrewarmConstant.cachedPickers[configuration] ?? []
        cached.append(picker)
        PrewarmConstant.cachedPickers[configuration] = cached
    }

    private static func decrementPendingCountLocked(for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard let pendingCount = PrewarmConstant.pendingCreationCounts[configuration] else { return }

        if pendingCount <= 1 {
            PrewarmConstant.pendingCreationCounts[configuration] = nil
        }
        else {
            PrewarmConstant.pendingCreationCounts[configuration] = pendingCount - 1
        }
    }

    private static func continueProcessingLocked() {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        if let nextConfiguration = nextConfigurationNeedingCreationLocked() {
            scheduleCreationLocked(for: nextConfiguration)
            return
        }

        finishProcessingLocked()
    }

    private static func finishProcessingLocked() {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        PrewarmConstant.isProcessingTopUps = false

        guard PrewarmConstant.pendingCompletions.isEmpty == false else { return }

        let pendingCompletions = PrewarmConstant.pendingCompletions
        PrewarmConstant.pendingCompletions = []

        pendingCompletions.forEach { $0.resolve(didPrewarm: true) }
    }

    private static func createPickerForCaching(for configuration: PrewarmConfiguration) -> HoundDatePicker {
        dispatchPrecondition(condition: .onQueue(.main))

        let picker = HoundDatePicker()
        configuration.apply(to: picker)
        picker.isHidden = true

        return picker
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
        scheduleTopUp(for: configuration)
        
        picker.configureLayoutPriorities(
            huggingPriority: huggingPriority,
            compressionResistancePriority: compressionResistancePriority
        )
        configuration.apply(to: picker)
        picker.isHidden = false
        
        return picker
    }
}
