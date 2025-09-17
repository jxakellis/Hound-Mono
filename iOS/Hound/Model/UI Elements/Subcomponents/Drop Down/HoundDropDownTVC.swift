//
//  HoundDropDownTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 5/2/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

class HoundDropDownTVC: HoundTableViewCell {
    private enum LayoutConstant {
        static let verticalInset = Constant.Constraint.Spacing.absoluteVertInset * 1.125
        static let horizontalInset = Constant.Constraint.Spacing.contentIntraHori
    }

    private enum Appearance {
        static let selectedBackgroundColor = UIColor.systemBlue
        static let deselectedBackgroundColor = UIColor.systemBackground
        static let selectedLabelColor = UIColor.white
        static let deselectedLabelColor = UIColor.label
    }

    // MARK: - Elements

    let label: HoundLabel = {
        let label = HoundLabel()
        // if change this then change estimatedHeight too
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        return label
    }()

    // MARK: - Properties

    static let singleLineHeight = LayoutConstant.verticalInset + Constant.Visual.Font.primaryRegularLabel.lineHeight + LayoutConstant.verticalInset
    static let reuseIdentifier = "HoundDropDownTVC"

    /// isSelected and setSelected are used and modified by the system when a user physically taps on a cell. If we use either of these, this will mess up our own tracking and processes for the selection process
    private(set) var isCustomSelected: Bool = false

    // MARK: - Functions

    /// isSelected and setSelected are used and modified by the system when a user physically taps on a cell. If we use either of these, this will mess up our own tracking and processes for the selection process
    func setCustomSelected(_ selected: Bool, animated: Bool) {
        // DO NOT INVOKE DEFAULT IMPLEMENTATION OF super.setSelected(selected, animated: animated)
        guard selected != isCustomSelected else { return }

        isCustomSelected = selected

        guard animated else {
            UIView.performWithoutAnimation {
                self.applySelectionAppearance(selected)
            }
            return
        }

        UIView.transition(
            with: contentView,
            duration: Constant.Visual.Animation.selectSingleElement,
            options: .transitionCrossDissolve,
            animations: {
                self.applySelectionAppearance(selected)
            },
            completion: nil
        )
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)
    }

    override func setupConstraints() {
        super.setupConstraints()
        let bottomConstraint = label.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -LayoutConstant.verticalInset)
        bottomConstraint.priority = .defaultHigh

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: contentView.topAnchor, constant: LayoutConstant.verticalInset),
            bottomConstraint,
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: LayoutConstant.horizontalInset),
            label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -LayoutConstant.horizontalInset)
        ])
    }

    private func applySelectionAppearance(_ selected: Bool) {
        contentView.backgroundColor = selected ? Appearance.selectedBackgroundColor : Appearance.deselectedBackgroundColor
        label.textColor = selected ? Appearance.selectedLabelColor : Appearance.deselectedLabelColor
    }
}
