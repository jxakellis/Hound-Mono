//
//  LogTVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/18/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogTVCDelegate: AnyObject {
    func didUpdateLogLikes(sender: Sender, dogUUID: UUID, log: Log)
    func shouldShowLogLikes(log: Log)
}

private final class LogLikeSpacerCVC: UICollectionViewCell {
    private var widthConstraint: Constraint?
    private var heightConstraint: Constraint?
    static let reuseIdentifier = "LogLikeSpacerCVC"
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        contentView.alpha = 0
        
        let spacerView = UIView()
        spacerView.isUserInteractionEnabled = false
        spacerView.alpha = 0
        contentView.addSubview(spacerView)
        spacerView.snp.makeConstraints { make in
            // Center the spacer view and give it explicit size constraints.
            // Using edges plus width/height causes Auto Layout conflicts when the
            // collection view calculates the cell's size, because the contentView
            // has its own encapsulated width/height. Centering avoids pinning to
            // those edges while still allowing the cell to have a defined size.
            make.center.equalToSuperview()
            widthConstraint = make.width.equalTo(0).constraint
            heightConstraint = make.height.equalTo(0).constraint
        }
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    @available(*, unavailable, message: "XIB is not supported")
    override func awakeFromNib() {
        super.awakeFromNib()
        fatalError("XIB is not supported")
    }
    
    func setSize(width: CGFloat, height: CGFloat) {
        widthConstraint?.update(offset: width)
        heightConstraint?.update(offset: height)
    }
}

final class LogTVC: HoundTableViewCell, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    // MARK: - UICollectionViewDataSource
    
    func collectionView(_: UICollectionView, numberOfItemsInSection _: Int) -> Int {
        return infoItems.count + (shouldReserveLikeButtonSpace ? 1 : 0)
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if shouldReserveLikeButtonSpace && indexPath.item == infoItems.count {
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LogLikeSpacerCVC.reuseIdentifier, for: indexPath) as? LogLikeSpacerCVC else {
                return UICollectionViewCell()
            }
            cell.setSize(width: likeButtonDimension, height: likeButtonDimension)
            return cell
        }
        
        guard indexPath.item < infoItems.count,
              let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: HoundInfoBubbleCVC.reuseIdentifier,
                for: indexPath
              ) as? HoundInfoBubbleCVC else {
            return UICollectionViewCell()
        }
        cell.setup(text: infoItems[indexPath.item])
        
        let layout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout
        let sectionInset = layout?.sectionInset ?? .zero
        let maxWidth = collectionView.bounds.width - sectionInset.left - sectionInset.right
        cell.setMaxWidth(maxWidth)
        
        return cell
    }

    // MARK: - UICollectionViewDelegateFlowLayout

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        if shouldReserveLikeButtonSpace && indexPath.item == infoItems.count {
            let dimension = likeButtonDimension
            return CGSize(width: dimension, height: dimension)
        }

        guard indexPath.item < infoItems.count else { return .zero }

        let layout = collectionViewLayout as? UICollectionViewFlowLayout
        let inset = layout?.sectionInset ?? .zero
        let maxWidth = collectionView.bounds.width - inset.left - inset.right

        infoBubbleSizingCell.setMaxWidth(maxWidth)
        infoBubbleSizingCell.setup(text: infoItems[indexPath.item])

        let targetSize = infoBubbleSizingCell.contentView.systemLayoutSizeFitting(
            CGSize(width: maxWidth, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .fittingSizeLevel,
            verticalFittingPriority: .fittingSizeLevel
        )

        return CGSize(width: ceil(targetSize.width), height: ceil(targetSize.height))
    }
    
    // MARK: - Elements
    
    let containerView: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.systemBackground
        return view
    }()

    private let syncStatusIndicatorImageView = HoundSyncStatusIndicatorImageView()

    private let logActionIconLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.textAlignment = .center
        // same as ReminderTVC
        label.font = UIFont.systemFont(ofSize: 42.5, weight: .medium)
        return label
    }()
    
    private let dogNameLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        return label
    }()
    
    private let logStartToEndDateLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.textAlignment = .right
        label.font = Constant.Visual.Font.secondaryRegularLabel
        return label
    }()
    
    private lazy var dogNameLogDateStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(dogNameLabel)
        stack.addArrangedSubview(logStartToEndDateLabel)
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.alignment = .center
        return stack
    }()
    
    private lazy var logActionTextLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.font = Constant.Visual.Font.primaryRegularLabel
        return label
    }()
    
    private let logDurationLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.textAlignment = .right
        label.font = Constant.Visual.Font.secondaryRegularLabel
        return label
    }()
    
    private lazy var logActionLogDurationStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logActionTextLabel)
        stack.addArrangedSubview(logDurationLabel)
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.alignment = .center
        return stack
    }()
    
    private lazy var dogNameLogDateLogActionLogDurationStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(dogNameLogDateStack)
        stack.addArrangedSubview(logActionLogDurationStack)
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()
    
    private lazy var topStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(logActionIconLabel)
        stack.addArrangedSubview(dogNameLogDateLogActionLogDurationStack)
        stack.axis = .horizontal
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.distribution = .fill
        stack.alignment = .center
        return stack
    }()
    
    private lazy var likeButton: HoundButton = {
        let button = HoundButton(type: .system)
        button.setImage(UIImage(systemName: "heart"), for: .normal)
        button.setImage(UIImage(systemName: "heart.fill"), for: .selected)
        var configuration = UIButton.Configuration.plain()
        configuration.baseForegroundColor = .systemGray2
        button.configuration = configuration
        button.changesSelectionAsPrimaryAction = false
        button.configurationUpdateHandler = { button in
            var config = button.configuration
            config?.baseForegroundColor = button.isSelected ? .systemPink : .systemGray2
            config?.background.backgroundColor = .clear
            button.configuration = config
        }
        
        let likeAction = UIAction { [weak self] _ in
            guard let self else { return }
            guard let dogUUID = self.dogUUID, let logToUpdate = self.log else { return }
            guard let userId = UserInformation.userId else { return }
            
            HapticsManager.selectionChanged()
            
            HintBubbleManager.shared.hide(.logDoubleTapToLike(familyMemberName: Constant.Visual.Text.unknownName), animated: true)
            
            let currentlyLiked = logToUpdate.likedByUserIds.contains(userId)
            logToUpdate.setLogLike(!currentlyLiked)
            delegate?.didUpdateLogLikes(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, log: logToUpdate)
            updateLikeButtonBadge(animated: true)
            
            // do NOT change button.isEnabled here. it messed with the animation (isSelected can't be true when enabled is false)
            LogsRequest.update(
                dogUUID: dogUUID,
                dogLogs: [logToUpdate],
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { updatedLogs, responseStatus, _ in
                guard responseStatus != .failureResponse, let updatedLog = updatedLogs.first else {
                    // undo the like b/c it failed
                    logToUpdate.setLogLike(currentlyLiked)
                    self.delegate?.didUpdateLogLikes(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, log: logToUpdate)
                    self.updateLikeButtonBadge(animated: true)
                    return
                }
                
                // use server-returned log to ensure local state matches persisted value
                self.log = updatedLog
                self.delegate?.didUpdateLogLikes(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, log: updatedLog)
                self.updateLikeButtonBadge(animated: false)
            }
        }
        
        let showLikesAction = UIAction { [weak self] _ in
            guard let self else { return }
            guard let log else { return }
            
            HapticsManager.selectionChanged()
            
            delegate?.shouldShowLogLikes(log: log)
        }
        
        let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLikeButtonLongPress(_:)))
        
        button.addAction(likeAction, for: .touchUpInside)
        button.addGestureRecognizer(longPressGesture)
        return button
    }()
    
    private lazy var infoBubbleCollectionView: UICollectionView = {
        let layout = HoundLeftAlignedCollectionViewFlowLayout()
        layout.minimumInteritemSpacing = Constant.Constraint.Spacing.contentIntraHori
        layout.minimumLineSpacing = Constant.Constraint.Spacing.contentIntraVert
        // Explicit sizing avoids Auto Layout inconsistencies that caused the
        // like button placeholder to misbehave.
        layout.estimatedItemSize = .zero
        layout.scrollDirection = .vertical
        
        let collectionView = HoundIntrinsicCollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.register(HoundInfoBubbleCVC.self, forCellWithReuseIdentifier: HoundInfoBubbleCVC.reuseIdentifier)
        collectionView.register(LogLikeSpacerCVC.self, forCellWithReuseIdentifier: LogLikeSpacerCVC.reuseIdentifier)
        collectionView.isScrollEnabled = false
        collectionView.isUserInteractionEnabled = false
        collectionView.dataSource = self
        collectionView.delegate = self
        
        return collectionView
    }()
    
    private lazy var doubleTapToLikeGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTapToLike(_:)))
        gesture.numberOfTapsRequired = 2
        gesture.cancelsTouchesInView = true
        gesture.delaysTouchesBegan = true
        return gesture
    }()
    
    @objc private func handleLikeButtonLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return } // Only trigger once per long-press
        guard let log else { return }
        HapticsManager.selectionChanged()
        delegate?.shouldShowLogLikes(log: log)
    }
    
    @objc private func handleDoubleTapToLike(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        likeButton.sendActions(for: .touchUpInside)
    }
    
    /// Trigger the like button action, used for swipe gestures.
    func toggleLike() {
        likeButton.sendActions(for: .touchUpInside)
    }
    
    // MARK: - Properties
    
    static let reuseIdentifier = "LogTVC"
    
    private var infoItems: [String] = []
    private var shouldReserveLikeButtonSpace = false
    private var likeButtonDimension: CGFloat = 0.0
    /// Reusable sizing cell for calculating info bubble dimensions.
    private let infoBubbleSizingCell = HoundInfoBubbleCVC()
    
    private weak var delegate: LogTVCDelegate?
    private var dogUUID: UUID?
    private var log: Log?
    
    // MARK: - Setup
    
    /// Configure the cell’s labels and adjust dynamic constraints based on the provided Log
    func setup(delegate: LogTVCDelegate, dogName: String, dogUUID: UUID, log: Log, sort: LogsSort, filter: LogsFilter) {
        self.delegate = delegate
        self.dogUUID = dogUUID
        self.log = log
        updateSyncStatusIndicator(for: log)

        // depending on the different sort methods, the logs displayed will be grouped and displayed by different dates, thus affecting the headers (e.g. you have a group "Today" of logs but that could be Today for start date, or created date, etc...
        // thus if times are relative, e.g. 8:50AM, they need to be relative to this header
        let cellGroupedByDate = sort.dateType.dateForDateType(log)
        
        func convertDateToRelative(_ convert: Date) -> String {
            if Calendar.user.isDate(convert, inSameDayAs: cellGroupedByDate) {
                // date is same day as the header for this grouping of logs in the table
                // e.g. both may 15th, so we can simply display 8:50AM
                return convert.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: UserConfiguration.timeZone)
            }
            else {
                // date is a different day/month and potentially year from the header
                // e.g. this grouping is for may 15th but this date is from may 25th
                let cellGroupedByDateYear = Calendar.user.component(.year, from: cellGroupedByDate)
                let currentYear = Calendar.user.component(.year, from: Date())
                return convert.houndFormatted(.template(cellGroupedByDateYear == currentYear ? "MMMd" : "MMMdyy"), displayTimeZone: UserConfiguration.timeZone)
            }
        }
        
        logActionIconLabel.text = log.logActionType.emoji
        
        dogNameLabel.text = dogName
        
        logActionTextLabel.text = log.logActionType.convertToReadableName(customActionName: log.logCustomActionName, includeMatchingEmoji: false)
        
        // e.g., “7:53 AM”
        logStartToEndDateLabel.text = convertDateToRelative(log.logStartDate)
        
        if let logEndDate = log.logEndDate, log.logActionType.supportsEndDate {
            logStartToEndDateLabel.text = logStartToEndDateLabel.text?.appending(" - \(convertDateToRelative(logEndDate))")
        }
        
        let previousLogDurationText = logDurationLabel.text
        logDurationLabel.text = log.readableDuration
        
        updateLikeButtonBadge(animated: false)
        
        let previousInfoItems = infoItems
        let previousShouldReserveSpace = shouldReserveLikeButtonSpace
        infoItems = []
        if sort.dateType == .createdDate || filter.timeRangeField == .createdDate {
            let dateString = convertDateToRelative(log.logCreated)
            infoItems.append("Created: \(dateString)")
        }
        if sort.dateType == .modifiedDate || filter.timeRangeField == .modifiedDate {
            let dateString = convertDateToRelative(log.logLastModified ?? log.logCreated)
            infoItems.append("Modified: \(dateString)")
        }
        if let unitType = log.logUnitType, let numUnits = log.logNumberOfLogUnits, let unit = unitType.pluralReadableValueWithNumUnits(logNumberOfLogUnits: numUnits) {
            infoItems.append(unit)
        }
        infoItems.append(contentsOf: log.readableAttributeValues)
        let trimmedNote = log.logNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedNote.isEmpty == false {
            infoItems.append(trimmedNote)
        }
        
        contentView.layoutIfNeeded()
        likeButtonDimension = min(contentView.bounds.width * Constant.Constraint.Button.tinyHeightMultiplier, Constant.Constraint.Button.tinyMaxHeight)
        let shouldBeInStack = infoItems.isEmpty && logDurationLabel.text == nil
        
        // collectionView is inset on both sides by absoluteHoriInset, and cells have intra spacing between them
        let collectionWidth = contentView.bounds.width - Constant.Constraint.Spacing.absoluteHoriInset * 4
        // Determine if the like button's space needs to be reserved based on the actual layout of info bubbles
        shouldReserveLikeButtonSpace = !shouldBeInStack && needsLikeButtonSpace(collectionWidth: collectionWidth)
        
        let infoItemsChanged = previousInfoItems != infoItems || previousShouldReserveSpace != shouldReserveLikeButtonSpace
        if infoItemsChanged {
            infoBubbleCollectionView.reloadData()
            infoBubbleCollectionView.layoutIfNeeded()
            remakeInfoBubbleConstraints()
        }
        
        let logDurationChange = previousLogDurationText != logDurationLabel.text
        if logDurationChange || infoItemsChanged {
            remakeLikeButtonConstraints()
        }
        
        if logDurationChange || infoItemsChanged {
            // cell's height changed so table view needs to relay it out to give it the proper vertical space it needs
            findParentTableViewAndRelayoutCells()
        }
    }
    
    // MARK: - Functions
    
    private func needsLikeButtonSpace(collectionWidth: CGFloat) -> Bool {
        let spacing = Constant.Constraint.Spacing.contentIntraHori
        let likeWidth = likeButtonDimension
        
        // Use a sizing cell to calculate each bubble's width accurately
        let sizingCell = infoBubbleSizingCell
        sizingCell.setMaxWidth(collectionWidth)
        
        var currentLineWidth: CGFloat = 0
        
        // Lay out all info bubbles and keep track of the width used on the
        // final line. Once all bubbles are accounted for, we can determine if
        // the like button fits on that same line.
        for text in infoItems {
            sizingCell.setup(text: text)
            let targetSize = sizingCell.contentView.systemLayoutSizeFitting(
                CGSize(width: collectionWidth, height: UIView.layoutFittingCompressedSize.height),
                withHorizontalFittingPriority: .fittingSizeLevel,
                verticalFittingPriority: .fittingSizeLevel
            )
            let itemWidth = ceil(targetSize.width)
            
            if currentLineWidth == 0 {
                currentLineWidth = itemWidth
            }
            else if currentLineWidth + spacing + itemWidth <= collectionWidth {
                currentLineWidth += spacing + itemWidth
            }
            else {
                // Item wraps to a new line, so start tracking width for that line
                currentLineWidth = itemWidth
            }
        }
        
        // After placing all bubbles, determine if adding the like button would
        // exceed the available width on the last line. If so, space needs to be
        // reserved in the collection view via the invisible placeholder cell.
        return currentLineWidth + spacing + likeWidth > collectionWidth
    }
    
    private func updateLikeButtonBadge(animated: Bool) {
        updateSyncStatusIndicator(for: log)
        let duration = animated ? Constant.Visual.Animation.selectSingleElement : 0.0
        
        let isLikedByUser: Bool
        if let userId = UserInformation.userId {
            isLikedByUser = log?.likedByUserIds.contains(userId) == true
        }
        else {
            isLikedByUser = false
        }
        let isLikedBySomeoneElse = log?.likedByUserIds.contains(where: { $0 != UserInformation.userId }) ?? false
        
        let updateBlock = {
            self.likeButton.isSelected = isLikedByUser
            self.likeButton.badgeValue = self.log?.likedByUserIds.count
            self.likeButton.badgeVisible = isLikedBySomeoneElse
        }
        
        if duration > 0 {
            UIView.transition(with: likeButton, duration: duration, options: [.transitionCrossDissolve], animations: updateBlock, completion: nil)
        }
        else {
            updateBlock()
        }
    }

    private func updateSyncStatusIndicator(for log: Log?) {
        let needsSync = log?.offlineModeComponents.needsSyncedWithHoundServer == true
        syncStatusIndicatorImageView.setIndicatorVisible(needsSync)
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        contentView.addSubview(containerView)
        containerView.addSubview(syncStatusIndicatorImageView)
        containerView.addSubview(topStack)
        containerView.addSubview(infoBubbleCollectionView)
        containerView.addSubview(likeButton)
        containerView.addGestureRecognizer(doubleTapToLikeGesture)
    }
    
    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        guard let tableView = closestTableView else { return }
        tableView.gestureRecognizers?
            .compactMap { $0 as? UITapGestureRecognizer }
            .filter { $0.numberOfTapsRequired == 1 }
            .forEach { $0.require(toFail: doubleTapToLikeGesture) }
    }
    
    private func remakeLikeButtonConstraints() {
        let shouldBeInStack = infoItems.isEmpty && logDurationLabel.text == nil
        
        likeButton.snp.remakeConstraints { make in
            if shouldBeInStack {
                make.centerY.equalTo(logActionLogDurationStack.snp.centerY)
            }
            else {
                make.top.greaterThanOrEqualTo(topStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            }
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.contentIntraVert)
            make.trailing.equalTo(containerView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            
            make.height.equalTo(contentView.snp.width).multipliedBy(Constant.Constraint.Button.tinyHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.tinyMaxHeight)
            make.width.equalTo(likeButton.snp.height)
        }
    }
    
    private func remakeInfoBubbleConstraints() {
        // topStack can conflict with infoBubbleCollectionView before its remade
        infoBubbleCollectionView.snp.removeConstraints()
        
        infoBubbleCollectionView.isHidden = infoItems.isEmpty
        
        infoBubbleCollectionView.snp.makeConstraints { make in
            make.leading.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        guard !infoItems.isEmpty else {
            return
        }
        
        infoBubbleCollectionView.snp.makeConstraints { make in
            make.top.equalTo(topStack.snp.bottom).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.contentIntraVert)
            make.trailing.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        containerView.snp.makeConstraints { make in
            make.top.equalTo(contentView.snp.top)
            // Use .high priority to avoid breaking during table view height estimation
            make.bottom.equalTo(contentView.snp.bottom).priority(.high)
            make.horizontalEdges.equalTo(contentView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        syncStatusIndicatorImageView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top).offset(Constant.Constraint.Spacing.contentTightIntraVert)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.contentTightIntraHori)
            make.size.equalTo(HoundSyncStatusIndicatorImageView.defaultSize)
        }

        topStack.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top).offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.trailing.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        remakeInfoBubbleConstraints()

        remakeLikeButtonConstraints()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        syncStatusIndicatorImageView.setIndicatorVisible(false)
    }
}
