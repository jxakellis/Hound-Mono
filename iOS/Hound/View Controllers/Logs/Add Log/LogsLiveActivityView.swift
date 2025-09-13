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
    
    // MARK: - Properties
    
    private var timer: Timer?
    private var startDate: Date?
    private var logActionType: LogActionType?
    
    var onStop: (() -> Void)?
    
    // MARK: - Main
    
    deinit {
        timer?.invalidate()
    }
    
    // MARK: - Setup
    
    func configure(logActionType: LogActionType, startDate: Date) {
        self.logActionType = logActionType
        self.startDate = startDate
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
        addSubview(durationLabel)
        addSubview(stopButton)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        durationLabel.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
        }
        
        stopButton.snp.makeConstraints { make in
            make.leading.equalTo(durationLabel.snp.trailing).offset(Constant.Constraint.Spacing.contentTightIntraHori)
            make.trailing.equalToSuperview()
            make.centerY.equalTo(durationLabel)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            make.width.equalTo(stopButton.snp.height)
        }
    }
    
   
}
