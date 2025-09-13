//
//  LogsLiveActivityView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit
import SnapKit

final class LogsLiveActivityView: HoundView {

    // MARK: - Elements
    private let logTypeLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textColor = .label
        return label
    }()

    private let startTimeLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = .secondaryLabel
        return label
    }()

    private let durationLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        label.textAlignment = .center
        label.textColor = .systemRed
        label.text = "00:00"
        return label
    }()
    
    private lazy var stopButton: HoundButton = {
        let button = HoundButton()
        button.setImage(UIImage(systemName: "stop.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemRed, backgroundCircleTintColor: .secondarySystemBackground))
        button.addTarget(self, action: #selector(didTouchUpInsideStop), for: .touchUpInside)
        return button
    }()

    private lazy var infoStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraHori
        stack.addArrangedSubview(startTimeLabel)
        stack.addArrangedSubview(durationLabel)
        stack.addArrangedSubview(stopButton)
        return stack
    }()

    private lazy var containerStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        stack.addArrangedSubview(logTypeLabel)
        stack.addArrangedSubview(infoStack)
        return stack
    }()
    
    // MARK: - Properties
    
    private var timer: Timer?
    private var startDate: Date?

    var onStop: (() -> Void)?
    
    // MARK: - Main
    
    deinit {
        timer?.invalidate()
    }
    
    // MARK: - Setup
    
    func configure(logActionType: LogActionType, startDate: Date) {
        self.startDate = startDate
        logTypeLabel.text = logActionType.readableValue
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        startTimeLabel.text = formatter.string(from: startDate)
        startTimer()
    }
    
    // MARK: - Functions
    
    @objc private func didTouchUpInsideStop() {
        onStop?()
    }
    
    private func startTimer() {
        timer?.invalidate()
        updateDuration()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateDuration()
        }
    }
    
    private func updateDuration() {
        guard let start = startDate else { return }
        let interval = Date().timeIntervalSince(start)
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .positional
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.zeroFormattingBehavior = .pad
        durationLabel.text = formatter.string(from: interval)
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        addSubview(containerStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        containerStack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        stopButton.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            make.width.equalTo(stopButton.snp.height)
        }
    }

    
}
