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
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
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
        applyUserConfiguration()

        HoundSizeDebugView.install(on: self)
    }

    fileprivate func applyUserConfiguration() {
        timeZone = UserConfiguration.timeZone
        let baseLocale = Locale.autoupdatingCurrent
        let localeIdentifier = UserConfiguration.is24HourTime
            ? baseLocale.identifier + "-u-hc-h23"
            : baseLocale.identifier + "-u-hc-h12"
        locale = Locale(identifier: localeIdentifier)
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

    private struct PrewarmTask {
        let configuration: PrewarmConfiguration
        let behavior: PrewarmBehavior
    }

    enum PrewarmBehavior {
        case blocking
        case deferred

        fileprivate var creationSpacing: TimeInterval {
            switch self {
            case .blocking:
                return PrewarmConstant.blockingCreationSpacing
            case .deferred:
                return PrewarmConstant.deferredCreationSpacing
            }
        }

        fileprivate var logDescription: String {
            switch self {
            case .blocking:
                return "blocking"
            case .deferred:
                return "deferred"
            }
        }
    }

    private enum PrewarmConstant {
        static var cachedPickers: [PrewarmConfiguration: [HoundDatePicker]] = [:]
        static var pendingTasks: [PrewarmTask] = []
        static var pendingTaskCounts: [PrewarmConfiguration: Int] = [:]
        static var inFlightTaskCounts: [PrewarmConfiguration: Int] = [:]
        static var pendingCompletions: [PrewarmCompletion] = []
        static var isProcessingTopUps = false
        static var cachedPickersCreatedDuringRun = 0
        static var currentRunStartTime: CFAbsoluteTime?
        static let cacheTargetCountPerConfiguration = 4
        static let blockingCreationSpacing: TimeInterval = 0.0001
        static let deferredCreationSpacing: TimeInterval = 0.5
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
        static let logTimeFractionDigits = 3
        static let logTimeFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.minimumFractionDigits = logTimeFractionDigits
            formatter.maximumFractionDigits = logTimeFractionDigits
            formatter.minimumIntegerDigits = 1
            return formatter
        }()
    }
    
    /// Prewarm frequently used date picker configurations so the first on-screen presentation does not stutter.
    /// - Parameters:
    ///   - behavior: The scheduling strategy used for any newly queued picker creation work.
    ///   - completionQueue: The queue that should be used when invoking the completion handler.
    ///   - completion: Invoked once the cache has reached the desired warm state or immediately when no work is needed.
    /// - Returns: `true` when prewarming work is required and the completion handler will be invoked asynchronously.
    @discardableResult
    static func prewarmIfNeeded(
        behavior: PrewarmBehavior = .deferred,
        completionQueue: DispatchQueue = .main,
        completion: @escaping (_ didPrewarm: Bool) -> Void
    ) -> Bool {
        var requiresPrewarm = false
        var queuedCount = 0

        PrewarmConstant.prewarmStateQueue.sync {
            let needsPrewarm = workIsInFlightLocked() || PrewarmConstant.configurations.contains { missingCountLocked(for: $0) > 0 }

            guard needsPrewarm else { return }

            requiresPrewarm = true

            let pendingCompletion = PrewarmCompletion(queue: completionQueue, handler: completion)
            PrewarmConstant.pendingCompletions.append(pendingCompletion)

            PrewarmConstant.configurations.forEach { configuration in
                queuedCount += enqueueTopUpLocked(for: configuration, behavior: behavior)
            }

            if behavior == .blocking {
                elevatePendingTasksLocked(to: .blocking)
            }

            startProcessingLocked()
        }

        guard requiresPrewarm else {
            completionQueue.async {
                completion(false)
            }
            return false
        }

        if behavior == .blocking {
            if queuedCount > 0 {
                HoundLogger.UI.components.debug(
                    "HoundDatePicker.prewarm: queued \(queuedCount) \(behavior.logDescription) pickers"
                )
            }
            else {
                HoundLogger.UI.components.debug(
                    "HoundDatePicker.prewarm: awaiting existing \(behavior.logDescription) work"
                )
            }
        }

        return true
    }

    private static func scheduleTopUp(for configuration: PrewarmConfiguration, behavior: PrewarmBehavior) {
        PrewarmConstant.prewarmStateQueue.async {
            _ = enqueueTopUpLocked(for: configuration, behavior: behavior)
            startProcessingLocked()
        }
    }

    private static func workIsInFlightLocked() -> Bool {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))
        return PrewarmConstant.isProcessingTopUps || PrewarmConstant.pendingTasks.isEmpty == false
    }

    private static func missingCountLocked(for configuration: PrewarmConfiguration) -> Int {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))
        let cachedCount = PrewarmConstant.cachedPickers[configuration]?.count ?? 0
        let pendingCount = PrewarmConstant.pendingTaskCounts[configuration] ?? 0
        let inFlightCount = PrewarmConstant.inFlightTaskCounts[configuration] ?? 0
        let missing = PrewarmConstant.cacheTargetCountPerConfiguration - (cachedCount + pendingCount + inFlightCount)
        return max(0, missing)
    }

    @discardableResult
    private static func enqueueTopUpLocked(for configuration: PrewarmConfiguration, behavior: PrewarmBehavior) -> Int {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        let missingCount = missingCountLocked(for: configuration)
        guard missingCount > 0 else { return 0 }

        let tasks = Array(repeating: PrewarmTask(configuration: configuration, behavior: behavior), count: missingCount)
        PrewarmConstant.pendingTasks.append(contentsOf: tasks)
        let pendingCount = PrewarmConstant.pendingTaskCounts[configuration] ?? 0
        PrewarmConstant.pendingTaskCounts[configuration] = pendingCount + missingCount

        return missingCount
    }

    private static func startProcessingLocked() {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard PrewarmConstant.isProcessingTopUps == false else { return }
        guard let task = nextTaskLocked() else { return }

        PrewarmConstant.isProcessingTopUps = true
        PrewarmConstant.cachedPickersCreatedDuringRun = 0
        PrewarmConstant.currentRunStartTime = CFAbsoluteTimeGetCurrent()
        let totalTasks = PrewarmConstant.pendingTasks.count + 1
        HoundLogger.UI.components.debug("HoundDatePicker.prewarm: starting run with \(totalTasks) pickers")
        scheduleCreationLocked(for: task)
    }

    private static func nextTaskLocked() -> PrewarmTask? {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard PrewarmConstant.pendingTasks.isEmpty == false else { return nil }

        let taskIndex: Int
        if let blockingIndex = PrewarmConstant.pendingTasks.firstIndex(where: { $0.behavior == .blocking }) {
            taskIndex = blockingIndex
        }
        else {
            taskIndex = 0
        }

        let task = PrewarmConstant.pendingTasks.remove(at: taskIndex)
        let configuration = task.configuration
        if let pendingCount = PrewarmConstant.pendingTaskCounts[configuration] {
            if pendingCount <= 1 {
                PrewarmConstant.pendingTaskCounts[configuration] = nil
            }
            else {
                PrewarmConstant.pendingTaskCounts[configuration] = pendingCount - 1
            }
        }

        return task
    }

    private static func scheduleCreationLocked(for task: PrewarmTask) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        incrementInFlightCountLocked(for: task.configuration)
        let workItem = DispatchWorkItem {
            let picker = createPickerForCaching(for: task.configuration)

            PrewarmConstant.prewarmStateQueue.async {
                appendToCacheLocked(picker, for: task.configuration)
                decrementInFlightCountLocked(for: task.configuration)
                PrewarmConstant.cachedPickersCreatedDuringRun += 1
                continueProcessingLocked()
            }
        }

        let delay = task.behavior.creationSpacing
        if delay == 0 {
            DispatchQueue.main.async(execute: workItem)
        }
        else {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
        }
    }

    private static func appendToCacheLocked(_ picker: HoundDatePicker, for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        var cached = PrewarmConstant.cachedPickers[configuration] ?? []
        cached.append(picker)
        PrewarmConstant.cachedPickers[configuration] = cached
    }

    private static func incrementInFlightCountLocked(for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        let currentCount = PrewarmConstant.inFlightTaskCounts[configuration] ?? 0
        PrewarmConstant.inFlightTaskCounts[configuration] = currentCount + 1
    }

    private static func decrementInFlightCountLocked(for configuration: PrewarmConfiguration) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard let currentCount = PrewarmConstant.inFlightTaskCounts[configuration] else { return }

        if currentCount <= 1 {
            PrewarmConstant.inFlightTaskCounts[configuration] = nil
        }
        else {
            PrewarmConstant.inFlightTaskCounts[configuration] = currentCount - 1
        }
    }

    private static func continueProcessingLocked() {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        if let nextTask = nextTaskLocked() {
            scheduleCreationLocked(for: nextTask)
            return
        }

        finishProcessingLocked()
    }

    private static func finishProcessingLocked() {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        PrewarmConstant.isProcessingTopUps = false
        let createdCount = PrewarmConstant.cachedPickersCreatedDuringRun
        let elapsedSeconds: TimeInterval
        if let startTime = PrewarmConstant.currentRunStartTime {
            elapsedSeconds = max(0, CFAbsoluteTimeGetCurrent() - startTime)
        }
        else {
            elapsedSeconds = 0
        }
        let averageSeconds: TimeInterval
        if createdCount > 0 {
            averageSeconds = elapsedSeconds / Double(createdCount)
        }
        else {
            averageSeconds = 0
        }
        let elapsedDescription = PrewarmConstant.logTimeFormatter.string(from: NSNumber(value: elapsedSeconds)) ?? "0.000"
        let averageDescription = PrewarmConstant.logTimeFormatter.string(from: NSNumber(value: averageSeconds)) ?? "0.000"
        HoundLogger.UI.components.debug(
            "HoundDatePicker.prewarm: finished run (created \(createdCount) pickers, elapsed: \(elapsedDescription)s, avg: \(averageDescription)s)"
        )
        PrewarmConstant.currentRunStartTime = nil

        guard PrewarmConstant.pendingCompletions.isEmpty == false else {
            PrewarmConstant.cachedPickersCreatedDuringRun = 0
            return
        }

        let pendingCompletions = PrewarmConstant.pendingCompletions
        PrewarmConstant.pendingCompletions = []
        let didPrewarm = createdCount > 0
        PrewarmConstant.cachedPickersCreatedDuringRun = 0

        pendingCompletions.forEach { $0.resolve(didPrewarm: didPrewarm) }
    }

    private static func elevatePendingTasksLocked(to behavior: PrewarmBehavior) {
        dispatchPrecondition(condition: .onQueue(PrewarmConstant.prewarmStateQueue))

        guard behavior == .blocking else { return }

        if PrewarmConstant.pendingTasks.isEmpty == false {
            PrewarmConstant.pendingTasks = PrewarmConstant.pendingTasks.map { task in
                PrewarmTask(configuration: task.configuration, behavior: .blocking)
            }
        }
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
        scheduleTopUp(for: configuration, behavior: .deferred)
        
        picker.configureLayoutPriorities(
            huggingPriority: huggingPriority,
            compressionResistancePriority: compressionResistancePriority
        )
        picker.applyUserConfiguration()
        configuration.apply(to: picker)
        picker.isHidden = false

        return picker
    }
}
