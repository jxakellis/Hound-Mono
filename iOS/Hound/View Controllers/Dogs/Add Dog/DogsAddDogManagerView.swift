//
//  DogsAddDogManagerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/11/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddDogManagerViewDelegate: AnyObject {
    func didTapDogIcon()
    func didSelectInfo()
    func didSelectReminders()
    func didSelectAutomations()
}

final class DogsAddDogManagerView: HoundView, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {
    // MARK: - Sections

    private enum Section: Int, CaseIterable {
        case info, reminders, automations

        var emoji: String {
            switch self {
            case .info: return "ℹ️"
            case .reminders: return "🔔"
            case .automations: return "⚙️"
            }
        }
    }

    // MARK: - Elements

    private lazy var dogIconButton: HoundButton = {
        let button = HoundButton(huggingPriority: 290, compressionResistancePriority: 290)
        button.setTitle("Choose", for: .normal)
        button.setTitleColor(.placeholderText, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        button.backgroundColor = UIColor.systemBackground
        button.applyStyle(.borderThinGray)
        button.addTarget(self, action: #selector(didTapDogIconButton), for: .touchUpInside)
        return button
    }()

    private lazy var dogNameTextField: HoundTextField = {
        let textField = HoundTextField(huggingPriority: 290, compressionResistancePriority: 290)
        textField.delegate = self
        textField.placeholder = "Enter your dog's name..."
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.clearsOnBeginEditing = false
        textField.autocapitalizationType = .words
        textField.textContentType = .name
        return textField
    }()

    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.isScrollEnabled = false
        tableView.shouldAutomaticallyAdjustHeight = true
        tableView.register(DogsAddDogSectionTVC.self, forCellReuseIdentifier: DogsAddDogSectionTVC.reuseIdentifier)
        return tableView
    }()

    // MARK: - Properties

    weak var delegate: DogsAddDogManagerViewDelegate?
    private var reminderCount: Int = 0
    private var automationCount: Int = 0

    var dogName: String? { dogNameTextField.text }
    var dogIcon: UIImage? { dogIconButton.image(for: .normal) }

    func setDogNameError(_ message: String?) {
        dogNameTextField.errorMessage = message
    }

    func setDogIcon(_ image: UIImage?) {
        if let image = image {
            dogIconButton.setTitle(nil, for: .normal)
            dogIconButton.setImage(image, for: .normal)
        } else {
            dogIconButton.setImage(nil, for: .normal)
            dogIconButton.setTitle("Choose", for: .normal)
            dogIconButton.setTitleColor(.placeholderText, for: .normal)
        }
    }

    func setup(delegate: DogsAddDogManagerViewDelegate, dogName: String?, dogIcon: UIImage?, reminderCount: Int, automationCount: Int) {
        self.delegate = delegate
        dogNameTextField.text = dogName
        setDogIcon(dogIcon)
        self.reminderCount = reminderCount
        self.automationCount = automationCount
        tableView.reloadData()
    }

    func updateCounts(reminderCount: Int, automationCount: Int) {
        self.reminderCount = reminderCount
        self.automationCount = automationCount
        tableView.reloadData()
    }

    // MARK: - Actions

    @objc private func didTapDogIconButton() {
        delegate?.didTapDogIcon()
    }

    // MARK: - TableView Data Source

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        Section.allCases.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let section = Section.allCases[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogSectionTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogSectionTVC {
            let title: String
            switch section {
            case .info:
                title = "Info"
            case .reminders:
                title = "Reminders (\(reminderCount))"
            case .automations:
                title = "Automations (\(automationCount))"
            }
            casted.setup(emoji: section.emoji, title: title)
            casted.containerView.roundCorners(setCorners: .all)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        switch Section.allCases[indexPath.row] {
        case .info:
            delegate?.didSelectInfo()
        case .reminders:
            delegate?.didSelectReminders()
        case .automations:
            delegate?.didSelectAutomations()
        }
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_: UITextField) -> Bool {
        if !(dogNameTextField.text ?? "").isEmpty {
            dogNameTextField.errorMessage = nil
        }
        endEditing(true)
        return false
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if !string.isEmpty {
            dogNameTextField.errorMessage = nil
        }
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else {
            return true
        }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        return updatedText.count <= Constant.Length.Dog.name
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(dogIconButton)
        addSubview(dogNameTextField)
        addSubview(tableView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        dogIconButton.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.equalToSuperview().offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Button.largeHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(dogIconButton.snp.height)
        }

        dogNameTextField.snp.makeConstraints { make in
            make.leading.equalTo(dogIconButton.snp.trailing).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.trailing.equalToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.centerY.equalTo(dogIconButton.snp.centerY)
            make.height.equalTo(self.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(dogIconButton.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalToSuperview()
            make.trailing.equalToSuperview()
            make.bottom.equalToSuperview()
        }
    }
}
