//
//  SettingsAboutPage.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/26/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsAboutVC: HoundScrollViewController {
    // MARK: - Elements

    private let pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView(huggingPriority: 360, compressionResistancePriority: 360)
        view.useLeftTextAlignment = false
        view.pageHeaderLabel.text = "About Hound"
        view.isDescriptionEnabled = true
        view.pageDescriptionLabel.text = "🐾   🦮   🐾   🦮  🐾   🦮  🐾"
        view.backButton.shouldDismissParentViewController = false
        return view
    }()

    private let storyHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 330, compressionResistancePriority: 330)
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.text = "My Story"
        return label
    }()

    private let paragraphsStackView: HoundStackView = {
        let stackView = HoundStackView()
        stackView.axis = .vertical
        stackView.spacing = Constant.Constraint.Spacing.contentIntraVert
        
        let paragraphLabels: [HoundLabel] = {
            let sentences: [String] = [
                "Hi! I'm Jonathan Xakellis. I created Hound in high school to help my family take better care of our dogs, Ginger and Penny, and I've kept developing it throughout college.",
                "I love collaborating with our community, so if you have an idea, drop it in the Feedback page - I read every note.",
                "P.S. Every dollar from Hound's subscriptions goes right back into the app."
            ]
            
            return sentences.map { text in
                let label = HoundLabel(huggingPriority: 320, compressionResistancePriority: 320)
                label.numberOfLines = 0
                label.lineBreakMode = .byWordWrapping
                label.adjustsFontSizeToFitWidth = false
                label.font = Constant.Visual.Font.primaryRegularLabel
                label.text = text
                return label
            }
        }()
        
        paragraphLabels.forEach { stackView.addArrangedSubview($0) }
        
        return stackView
    }()
    
    private let gingerHeader: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.text = "Ginger"
        return label
    }()

    private let gingerImageView: HoundImageView = {
        let imageView = HoundImageView()
        imageView.image = UIImage(named: "ginger")
        imageView.contentMode = .scaleAspectFill
        imageView.roundedCorners = .all
        return imageView
    }()
    
    private let pennyHeader: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.text = "Penny"
        return label
    }()

    private let pennyImageView: HoundImageView = {
        let imageView = HoundImageView()
        imageView.image = UIImage(named: "penny")
        imageView.contentMode = .scaleAspectFill
        imageView.roundedCorners = .all
        return imageView
    }()
    
    private lazy var contentStackView: HoundStackView = {
        let stackView = HoundStackView()
        stackView.axis = .vertical
        stackView.spacing = Constant.Constraint.Spacing.contentSectionVert
        
        stackView.addArrangedSubview(storyHeaderLabel)
        stackView.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: storyHeaderLabel)
        stackView.addArrangedSubview(paragraphsStackView)
        
        stackView.addArrangedSubview(gingerHeader)
        stackView.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: gingerHeader)
        stackView.addArrangedSubview(gingerImageView)
        stackView.addArrangedSubview(pennyHeader)
        stackView.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: pennyHeader)
        stackView.addArrangedSubview(pennyImageView)
        return stackView
    }()

    // MARK: - Main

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
        eligibleForGlobalPresenter = true

        pageHeaderView.backButton.addTarget(self, action: #selector(didTapBackButton(_:)), for: .touchUpInside)
    }

    @objc private func didTapBackButton(_: Any) {
        dismiss(animated: true)
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(contentStackView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }

        contentStackView.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }

        gingerImageView.snp.makeConstraints { make in
            make.height.equalTo(gingerImageView.snp.width)
        }

        pennyImageView.snp.makeConstraints { make in
            make.height.equalTo(pennyImageView.snp.width)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsAboutVC: PresentationQueueExclusive {}
