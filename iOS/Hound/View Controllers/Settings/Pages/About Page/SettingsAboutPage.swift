//
//  SettingsAboutPage.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/26/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

private enum SettingsAboutConstant {
    static let imageHeightMultiplier: CGFloat = 9.0 / 16.0
}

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
            // TODO write this
             let sentences: [String] = [
                "Hi! My name is Jonathan Xakellis. I have two dogs, Ginger and Penny, and created Hound to help my family better take care of them",
                "Hound is a student project. I started it in high school ",
                "",
                ""
            ]
            
            // TODO change these fonts/colors
            return sentences.map { text in
                let label = HoundLabel(huggingPriority: 320, compressionResistancePriority: 320)
                label.numberOfLines = 0
                label.lineBreakMode = .byWordWrapping
                label.adjustsFontSizeToFitWidth = false
                label.font = Constant.Visual.Font.secondaryColorDescLabel
                label.textColor = UIColor.label
                label.text = text
                return label
            }
        }()
        
        paragraphLabels.forEach { stackView.addArrangedSubview($0) }
        
        return stackView
    }()

    private let galleryHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 320, compressionResistancePriority: 320)
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.text = "Me & My Pets"
        return label
    }()

    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = Constant.Constraint.Spacing.contentSectionVert
        stackView.translatesAutoresizingMaskIntoConstraints = false
        return stackView
    }()

    private let firstImageView: HoundImageView = {
        // TODO add pics
        let imageView = HoundImageView(huggingPriority: 310, compressionResistancePriority: 310)
        imageView.image = UIImage(named: "aboutPagePic1")
        imageView.backgroundColor = UIColor.secondarySystemBackground
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.staticCornerRadius = Constant.Visual.Layer.defaultCornerRadius
        return imageView
    }()

    private let secondImageView: HoundImageView = {
        // TODO add pics
        let imageView = HoundImageView(huggingPriority: 300, compressionResistancePriority: 300)
        imageView.image = UIImage(named: "aboutPagePic2")
        imageView.backgroundColor = UIColor.secondarySystemBackground
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.staticCornerRadius = Constant.Visual.Layer.defaultCornerRadius
        return imageView
    }()

    // MARK: - Main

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
        eligibleForGlobalPresenter = true

        pageHeaderView.backButton.addTarget(self, action: #selector(didTapBackButton(_:)), for: .touchUpInside)
        
        // TODO fix this spacing and make more dynamic
        contentStackView.addArrangedSubview(storyHeaderLabel)
        contentStackView.addArrangedSubview(paragraphsStackView)
        contentStackView.addArrangedSubview(galleryHeaderLabel)
        contentStackView.addArrangedSubview(firstImageView)
        contentStackView.addArrangedSubview(secondImageView)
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

        firstImageView.snp.makeConstraints { make in
            make.height.equalTo(firstImageView.snp.width).multipliedBy(SettingsAboutConstant.imageHeightMultiplier)
        }

        secondImageView.snp.makeConstraints { make in
            make.height.equalTo(secondImageView.snp.width).multipliedBy(SettingsAboutConstant.imageHeightMultiplier)
        }
    }
}
