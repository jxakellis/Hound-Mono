//
//  LogsLiveActivityView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class LogsLiveActivityView: HoundView {

    // MARK: - Elements

    private let startTimeLabel: HoundLabel = {
        let label = HoundLabel()
        return label
    }()

    private let durationLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textAlignment = .center
        label.textColor = .systemRed
        return label
    }()
    
    private lazy var stopButton: HoundButton = {
        let button = HoundButton()
        button.setImage(UIImage(systemName: "stop.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemRed, backgroundCircleTintColor: .clear))
        button.addTarget(self, action: #selector(didTouchUpInsideStop), for: .touchUpInside)
        return button
    }()

    private lazy var infoStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.addArrangedSubview(startTimeLabel)
        stack.addArrangedSubview(durationLabel)
        stack.addArrangedSubview(stopButton)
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
    
    func configure(startDate: Date) {
        self.startDate = startDate
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.timeZone = UserConfiguration.timeZone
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
        addSubview(infoStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        infoStack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        stopButton.snp.makeConstraints { make in
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            make.width.equalTo(stopButton.snp.height)
        }
    }
}
