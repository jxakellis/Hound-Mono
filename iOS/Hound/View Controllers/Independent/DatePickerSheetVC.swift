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
        let picker = HoundDatePicker()
        picker.datePickerMode = .date
        picker.preferredDatePickerStyle = .wheels
        return picker
    }()

    private let cancelButton: HoundButton = {
        let button = HoundButton(huggingPriority: 490, compressionResistancePriority: 490)
        button.setImage(UIImage(systemName: "xmark.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .label, backgroundCircleTintColor: .systemBackground))
        button.shouldRoundCorners = true
        return button
    }()

    private let clearButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.setTitle("Clear", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDestructive)
        button.shouldInsetText = true
        return button
    }()

    private let doneButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.setTitle("Done", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)
        button.shouldInsetText = true
        return button
    }()

    private lazy var buttonStack: HoundStackView = {
        let spacer = UIView()
        let stack = HoundStackView(arrangedSubviews: [cancelButton, spacer, clearButton, doneButton])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return stack
    }()
    
    // MARK: - Properties
    
    weak var delegate: DatePickerSheetVCDelegate?

    private var detents: [HoundSheetDetent] = [.third]
    private var initialDetent: HoundSheetDetent = .third
    
    // MARK: - Setup
    
    func setup(
        initialDate: Date?,
        delegate: DatePickerSheetVCDelegate,
        detents: [HoundSheetDetent] = [.third],
        initialDetent: HoundSheetDetent = .third,
        datePickerMode: UIDatePicker.Mode = .date,
        showClearButton: Bool = true
    ) {
        self.delegate = delegate
        self.detents = detents
        self.initialDetent = initialDetent
        datePicker.datePickerMode = datePickerMode
        clearButton.isHidden = !showClearButton
        if let initialDate = initialDate {
            datePicker.date = initialDate
        }
    }
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        cancelButton.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        clearButton.addTarget(self, action: #selector(didTapClear), for: .touchUpInside)
        doneButton.addTarget(self, action: #selector(didTapDone), for: .touchUpInside)

        configureDetents(detents: detents, initialDetent: initialDetent)
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        view.addSubview(buttonStack)
        view.addSubview(datePicker)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        buttonStack.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        datePicker.snp.makeConstraints { make in
            make.top.equalTo(buttonStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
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
