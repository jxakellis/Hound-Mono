//
//  DatePickerSheetVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DatePickerSheetVCDelegate: AnyObject {
    func datePickerSheetVCDidCancel(_ vc: DatePickerSheetVC)
    func datePickerSheetVCDidClear(_ vc: DatePickerSheetVC)
    func datePickerSheetVC(_ vc: DatePickerSheetVC, didSelect date: Date)
}

final class DatePickerSheetVC: HoundViewController {
    // MARK: - Elements

    private let datePicker: HoundDatePicker = {
        let picker = HoundDatePicker.makePrewarmedPicker(style: .wheels, mode: .date)
        picker.datePickerMode = .date
        picker.preferredDatePickerStyle = .wheels
        return picker
    }()

    private let cancelButton: HoundButton = {
        let button = HoundButton(huggingPriority: 300, compressionResistancePriority: 300)
        button.setImage(UIImage(systemName: "xmark.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .label, backgroundCircleTintColor: .systemBackground))
        button.roundedCorners = .all
        button.staticCornerRadius = nil
        return button
    }()

    private let clearButton: HoundButton = {
        let button = HoundButton(huggingPriority: 300, compressionResistancePriority: 300)
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "trash.circle"), for: .normal)
        button.tintColor = UIColor.systemRed
        return button
    }()

    private let doneButton: HoundButton = {
        let button = HoundButton(huggingPriority: 300, compressionResistancePriority: 300)
        button.staticCornerRadius = nil
        button.setTitle("Done", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)
        return button
    }()

    // MARK: - Properties

    weak var delegate: DatePickerSheetVCDelegate?

    // MARK: - Setup

    func setup(
        initialDate: Date?,
        delegate: DatePickerSheetVCDelegate,
//        detents: [HoundSheetDetent] = HoundSheetDetent.allCases,
//        initialDetent: HoundSheetDetent = .medium,
        datePickerMode: UIDatePicker.Mode = .date,
        showClearButton: Bool = true,
        timeZone: TimeZone = .houndUTC
    ) {
        self.delegate = delegate
        datePicker.datePickerMode = datePickerMode
        clearButton.isHidden = !showClearButton
        datePicker.calendar = .fromZone(timeZone)
        datePicker.timeZone = timeZone
        if let initialDate {
            datePicker.date = initialDate
        }
        configureDetents(detents: [.medium], initialDetent: .medium)
    }

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        cancelButton.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        clearButton.addTarget(self, action: #selector(didTapClear), for: .touchUpInside)
        doneButton.addTarget(self, action: #selector(didTapDone), for: .touchUpInside)
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(cancelButton)
        view.addSubview(clearButton)
        view.addSubview(datePicker)
        view.addSubview(doneButton)
    }

    override func setupConstraints() {
        super.setupConstraints()
        cancelButton.snp.makeConstraints { make in
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(cancelButton.snp.height)
        }

        clearButton.snp.makeConstraints { make in
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(clearButton.snp.height)
        }

        datePicker.snp.makeConstraints { make in
            make.top.greaterThanOrEqualTo(cancelButton.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(doneButton.snp.top).offset(-Constant.Constraint.Spacing.contentTallIntraVert)
        }

        doneButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }

    // MARK: - Actions

    @objc private func didTapCancel() {
        delegate?.datePickerSheetVCDidCancel(self)
        dismiss(animated: true)
    }

    @objc private func didTapClear() {
        delegate?.datePickerSheetVCDidClear(self)
        dismiss(animated: true)
    }

    @objc private func didTapDone() {
        delegate?.datePickerSheetVC(self, didSelect: datePicker.date)
        dismiss(animated: true)
    }
}

// MARK: - PresentationQueueExclusive

extension DatePickerSheetVC: PresentationQueueExclusive {}
