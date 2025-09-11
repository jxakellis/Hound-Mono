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
    
    private let backButton: HoundButton = {
        let button = HoundButton()
        button.setTitle("Back", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.smallButton
        button.applyStyle(.buttonCancel)
        button.shouldInsetText = true
        return button
    }()
    
    private let clearButton: HoundButton = {
        let button = HoundButton()
        button.setTitle("Clear", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.smallButton
        button.applyStyle(.buttonDestructive)
        button.shouldInsetText = true
        return button
    }()
    
    private let doneButton: HoundButton = {
        let button = HoundButton()
        button.setTitle("Done", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.smallButton
        button.applyStyle(.buttonDefault)
        button.shouldInsetText = true
        return button
    }()
    
    private lazy var buttonStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [backButton, clearButton, doneButton])
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return stack
    }()
    
    // MARK: - Properties
    
    weak var delegate: DatePickerSheetVCDelegate?
    
    // MARK: - Setup
    
    func setup(initialDate: Date?, delegate: DatePickerSheetVCDelegate) {
        self.delegate = delegate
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
        
        backButton.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)
        clearButton.addTarget(self, action: #selector(didTapClear), for: .touchUpInside)
        doneButton.addTarget(self, action: #selector(didTapDone), for: .touchUpInside)
        
        if let sheet = sheetPresentationController {
            if #available(iOS 16.0, *) {
                let detent = UISheetPresentationController.Detent.custom(identifier: UISheetPresentationController.Detent.Identifier("datePickerSmall")) { _ in
                    300
                }
                sheet.detents = [detent]
            } else {
                sheet.detents = [.medium()]
            }
            sheet.prefersGrabberVisible = true
        }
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
            make.top.equalTo(view.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(view.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        datePicker.snp.makeConstraints { make in
            make.top.equalTo(buttonStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalTo(view.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
    
    // MARK: - Actions
    
    @objc private func didTapBack() {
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
