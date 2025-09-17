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
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .vertical)
        applyDefaultSetup()
    }

    init() {
        super.init(frame: .zero)
        let priority = UILayoutPriority.defaultLow.rawValue
        setContentHuggingPriority(UILayoutPriority(priority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(priority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(priority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(priority), for: .vertical)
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

    private enum PrewarmConstant {
        static var hasPrewarmedWheelPickers = false
        static var cachedWheelPickers: [HoundDatePicker] = []
        static let wheelPrewarmSize = CGSize(width: 320.0, height: 216.0)
    }

    /// Prewarm wheel-based date pickers so the first on-screen presentation does not stutter.
    static func prewarmWheelPickersIfNeeded() {
        let performPrewarm = {
            guard PrewarmConstant.hasPrewarmedWheelPickers == false else { return }
            PrewarmConstant.hasPrewarmedWheelPickers = true

            let dateAndTimePicker = HoundDatePicker()
            dateAndTimePicker.preferredDatePickerStyle = .wheels
            dateAndTimePicker.datePickerMode = .dateAndTime
            dateAndTimePicker.frame = CGRect(origin: .zero, size: PrewarmConstant.wheelPrewarmSize)
            dateAndTimePicker.isHidden = true
            dateAndTimePicker.setNeedsLayout()
            dateAndTimePicker.layoutIfNeeded()

            let datePicker = HoundDatePicker()
            datePicker.preferredDatePickerStyle = .wheels
            datePicker.datePickerMode = .date
            datePicker.frame = CGRect(origin: .zero, size: PrewarmConstant.wheelPrewarmSize)
            datePicker.isHidden = true
            datePicker.setNeedsLayout()
            datePicker.layoutIfNeeded()

            PrewarmConstant.cachedWheelPickers = [dateAndTimePicker, datePicker]
        }

        if Thread.isMainThread {
            performPrewarm()
        }
        else {
            DispatchQueue.main.async {
                performPrewarm()
            }
        }
    }
}
