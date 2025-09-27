//
//  DogsAddDogContactTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class DogsAddDogContactTVC: HoundTableViewCell {
    // MARK: - Elements
    
    let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBackground
        view.applyStyle(.borderThinGray)
        return view
    }()
    
    private let nameLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = .label
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        return label
    }()
    
    private let policyNumberLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isHidden = true
        return label
    }()
    
    private let addressLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isHidden = true
        return label
    }()
    
    private let phoneLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isHidden = true
        return label
    }()
    
    private let emailLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isHidden = true
        return label
    }()
    
    private let websiteLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isHidden = true
        return label
    }()
    
    private lazy var labelStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        stack.addArrangedSubview(nameLabel)
        stack.addArrangedSubview(policyNumberLabel)
        stack.addArrangedSubview(addressLabel)
        stack.addArrangedSubview(phoneLabel)
        stack.addArrangedSubview(emailLabel)
        stack.addArrangedSubview(websiteLabel)
        return stack
    }()
    
    private let chevronImageView: HoundImageView = {
        let imageView = HoundImageView()
        imageView.alpha = 0.75
        imageView.image = UIImage(systemName: "chevron.right")
        imageView.tintColor = UIColor.systemGray4
        return imageView
    }()
    
    private lazy var finalStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.addArrangedSubview(labelStack)
        stack.addArrangedSubview(chevronImageView)
        return stack
    }()

    private let syncStatusIndicatorImageView = HoundSyncStatusIndicatorImageView()

    // MARK: - Properties
    
    static let reuseIdentifier = "DogsAddDogContactTVC"
    
    // MARK: - Setup
    
    func setup(contact: DogContact) {
        syncStatusIndicatorImageView.setIndicatorVisible(contact.offlineModeComponents.needsSyncedWithHoundServer)
        nameLabel.text = contact.contactName
        let contactType = DogContactType.find(contactTypeId: contact.contactTypeId)
        
        if contactType.policyNumberEnabled, let policy = contact.contactPolicyNumber, !policy.isEmpty {
            policyNumberLabel.text = "Policy #: \(policy)"
            policyNumberLabel.isHidden = false
        }
        else {
            policyNumberLabel.isHidden = true
        }
        
        if contactType.addressEnabled {
            var parts: [String] = []
            if let a1 = contact.contactAddress1, !a1.isEmpty { parts.append(a1) }
            if let a2 = contact.contactAddress2, !a2.isEmpty { parts.append(a2) }
            var cityStateZip: [String] = []
            if let city = contact.contactCity, !city.isEmpty { cityStateZip.append(city) }
            if let state = contact.contactState, !state.isEmpty { cityStateZip.append(state) }
            if let zip = contact.contactZip, !zip.isEmpty { cityStateZip.append(zip) }
            if !cityStateZip.isEmpty { parts.append(cityStateZip.joined(separator: ", ")) }
            let addressText = parts.joined(separator: ", ")
            addressLabel.text = addressText
            addressLabel.isHidden = addressText.isEmpty
        }
        else {
            addressLabel.isHidden = true
        }
        
        if contactType.phoneEnabled, let phone = contact.contactPhone, !phone.isEmpty {
            phoneLabel.text = "Phone: \(phone)"
            phoneLabel.isHidden = false
        }
        else {
            phoneLabel.isHidden = true
        }
        
        if contactType.emailEnabled, let email = contact.contactEmail, !email.isEmpty {
            emailLabel.text = "Email: \(email)"
            emailLabel.isHidden = false
        }
        else {
            emailLabel.isHidden = true
        }
        
        if contactType.websiteEnabled, let website = contact.contactWebsite, !website.isEmpty {
            websiteLabel.text = "Website: \(website)"
            websiteLabel.isHidden = false
        }
        else {
            websiteLabel.isHidden = true
        }
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        containerView.addSubview(syncStatusIndicatorImageView)
        containerView.addSubview(finalStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        containerView.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top)
            make.bottom.equalTo(contentView.snp.bottom).priority(.high)
            make.leading.equalTo(contentView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(contentView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        syncStatusIndicatorImageView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.trailing.equalTo(containerView.snp.trailing).offset(-Constant.Constraint.Spacing.contentTightIntraHori)
            make.size.equalTo(HoundSyncStatusIndicatorImageView.defaultSize)
        }

        finalStack.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset * 1.5)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset * 1.5)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        chevronImageView.snp.makeConstraints { make in
            make.height.equalTo(contentView.snp.width).multipliedBy(Constant.Constraint.Button.chevronHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.chevronMaxHeight)
            make.width.equalTo(chevronImageView.snp.height).multipliedBy(Constant.Constraint.Button.chevronAspectRatio)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        syncStatusIndicatorImageView.setIndicatorVisible(false)
    }
}
