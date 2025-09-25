//
//  HoundDropDown.swift
//  HoundDropDown
//
//  Created by ems on 02/05/19.
//  Copyright © 2019 Majesco. All rights reserved.
//

import UIKit

enum HoundDropDownDirection {
    case down
    case up
}

enum HoundDropDownAutoscroll {
    /// Never autoscroll to a selected item
    case never
    /// Autoscroll only the first time the dropdown is opened
    case firstOpen
    /// Autoscroll every time the dropdown is opened
    case always
}

protocol HoundDropDownDataSource {
    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType)
    /// Returns number of rows in a given section of the dropDownMenu
    func numberOfRows(section: Int, identifier: any HoundDropDownType) -> Int
    /// Returns number section in the dropDownMenu
    func numberOfSections(identifier: any HoundDropDownType) -> Int
    
    /// Called when an item is selected in the dropdown menu
    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType)
    
    /// Returns index path of the first selected item if it exists
    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath?
}

private enum LocalConstant {
    static let showDuration = 0.7
    static let hideDuration = 0.5
    static let showDamping: CGFloat = 0.6
    static let hideDamping: CGFloat = 0.8
    static let showInitialVelocity: CGFloat = 0.05
    static let hideInitialVelocity: CGFloat = 0.3
    static let separatorAlpha: CGFloat = 0.1125
}

final class HoundDropDown<T: HoundDropDownType>: HoundView, UITableViewDelegate, UITableViewDataSource {
    
    typealias Identifier = T
    
    // MARK: - UITableViewDelegate & UITableViewDataSource
    
    func numberOfSections(in _: UITableView) -> Int {
        guard let identifier else {
            return 0
        }
        
        return (dropDownDataSource?.numberOfSections(identifier: identifier) ?? 0)
    }
    
    func tableView(_: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let identifier else {
            return 0
        }
        
        return (dropDownDataSource?.numberOfRows(section: section, identifier: identifier) ?? 0)
    }
    
    func tableView(_: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let identifier else {
            return HoundDropDownTVC()
        }
        
        let cell: HoundDropDownTVC = (dropDownTableView?.dequeueReusableCell(withIdentifier: HoundDropDownTVC.reuseIdentifier) as? HoundDropDownTVC ?? HoundDropDownTVC())

        dropDownDataSource?.setupCellForDropDown(cell: cell, indexPath: indexPath, identifier: identifier)

        let totalRowsInSection = dropDownDataSource?.numberOfRows(section: indexPath.section, identifier: identifier) ?? 0
        let lastRowIndex = max(totalRowsInSection - 1, 0)
        let isLastRow = indexPath.row >= lastRowIndex
        let separatorColor = UIColor.label.withAlphaComponent(LocalConstant.separatorAlpha)
        cell.configureSeparator(color: separatorColor, isHidden: isLastRow)

        return cell
    }
    
    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let identifier else {
            return
        }
        
        HapticsManager.selectionChanged()
        
        dropDownDataSource?.selectItemInDropDown(indexPath: indexPath, identifier: identifier)
    }
    
    // Converts `indexPath` into the index path expected by the data source when the dropdown is displayed in `.up` direction.
    //    private func translatedIndexPath(_ indexPath: IndexPath) -> IndexPath {
    //        guard direction == .up, let identifier else { return indexPath }
    //        let totalRows = dropDownDataSource?.numberOfRows(section: indexPath.section, identifier: identifier) ?? 0
    //        let newRow = max(totalRows - 1 - indexPath.row, 0)
    //        return IndexPath(row: newRow, section: indexPath.section)
    //    }
    
    // MARK: - Properties
    
    /// The DropDownIdentifier is to differentiate if you are using multiple Xibs
    private var identifier: Identifier?
    // Table View
    private(set) var dropDownTableView: HoundTableView?
    private var dropDownViewWidth: CGFloat = 0
    private var dropDownViewOffset: CGFloat = 0
    private var dropDownDataSource: HoundDropDownDataSource?
    private var direction: HoundDropDownDirection = .down
    private var autoscrollBehavior: HoundDropDownAutoscroll = .never
    private var didAutoScroll: Bool = false
    
    // Other Variables
    private var viewPositionReference: CGRect?
    private(set) var isDown: Bool = false
    
    // MARK: - DropDown Methods
    
    /// Make Table View Programatically
    func setupDropDown(
        identifier: Identifier,
        dataSource: HoundDropDownDataSource,
        viewPositionReference: CGRect,
        offset: CGFloat = Constant.Constraint.Spacing.contentTightIntraVert,
        direction: HoundDropDownDirection = .down,
        autoscrollBehavior: HoundDropDownAutoscroll = .never
    ) {
        self.identifier = identifier
        dropDownDataSource = dataSource
        self.viewPositionReference = viewPositionReference
        dropDownViewWidth = viewPositionReference.width
        dropDownViewOffset = offset
        self.direction = direction
        self.autoscrollBehavior = autoscrollBehavior
        didAutoScroll = false
        
        // The shadow on self so it can expand as much as it wants, border on dropDownTableView so it and the subviews can be masked / clipped.
        shadowColor = UIColor.label
        shadowOffset = CGSize(width: 0, height: direction == .down ? 2.5 : -2.5)
        shadowRadius = 5.0
        shadowOpacity = 0.5
        
        let originY: CGFloat
        if direction == .down {
            originY = viewPositionReference.maxY + offset
        }
        else {
            originY = viewPositionReference.minY - offset
        }
        frame = CGRect(x: viewPositionReference.minX, y: originY, width: 0, height: 0)
        
        let dropDownTableView = HoundTableView(frame: CGRect(x: 0, y: 0, width: 0, height: 0))
        self.dropDownTableView = dropDownTableView
        
        dropDownTableView.estimatedRowHeight = HoundDropDownTVC.singleLineHeight
        dropDownTableView.register(HoundDropDownTVC.self, forCellReuseIdentifier: HoundDropDownTVC.reuseIdentifier)
        
        // The shadow on self so it can expand as much as it wants, border on dropDownTableView so it and the subviews can be masked / clipped.
        dropDownTableView.applyStyle(.borderThinGray)
        
        dropDownTableView.delegate = self
        dropDownTableView.dataSource = self
        
        addSubview(dropDownTableView)
    }
    
    /// Update the reference frame used to position the dropdown
    func updateReferenceFrame(_ referenceFrame: CGRect) {
        viewPositionReference = referenceFrame
        dropDownViewWidth = referenceFrame.width
    }
    
    /// Shows Drop Down Menu, hides it if already present. The height of the dropdown shown will be equal to the rowHeight of the individual dropdown cells multiplied by the numberOfRowsToShow
    func showDropDown(numberOfRowsToShow numberOfRows: CGFloat, animated: Bool, direction: HoundDropDownDirection? = nil) {
        guard let identifier else {
            return
        }
        
        guard isDown == false else {
            hideDropDown(animated: animated)
            return
        }
        
        guard let dropDownTableView, let viewPositionReference else { return }
        
        self.direction = direction ?? self.direction
        
        let heightSpecifiedForNumberOfRows = numberOfRows * dropDownTableView.estimatedRowHeight
        let heightNeededToDisplayAllRows: CGFloat = {
            var heightNeeded: CGFloat = 0.0
            let numberOfSections = dropDownDataSource?.numberOfSections(identifier: identifier) ?? 0
            
            for i in 0 ..< numberOfSections {
                let numberOfRows = dropDownDataSource?.numberOfRows(section: i, identifier: identifier) ?? 0
                heightNeeded += CGFloat(numberOfRows) * dropDownTableView.estimatedRowHeight
            }
            
            return heightNeeded
        }()
        
        self.dropDownTableView?.isScrollEnabled = heightNeededToDisplayAllRows > heightSpecifiedForNumberOfRows
        
        self.dropDownTableView?.reloadData()
        self.dropDownTableView?.layoutIfNeeded()
        
        isDown = true
        let anchorY: CGFloat
        if direction == .down {
            anchorY = viewPositionReference.maxY + dropDownViewOffset
        }
        else {
            anchorY = viewPositionReference.minY - dropDownViewOffset
        }
        
        frame = CGRect(x: viewPositionReference.minX, y: anchorY, width: dropDownViewWidth, height: 0)
        dropDownTableView.frame = CGRect(x: 0, y: 0, width: dropDownViewWidth, height: 0)
        
        let shadowPad = max((shadowRadius ?? 0.0) + abs(shadowOffset?.height ?? 0.0), 0.0)
        
        let availableSpace: CGFloat
        if direction == .down {
            availableSpace = max((superview?.frame.height ?? 0.0) - anchorY - shadowPad, 0.0)
        }
        else {
            availableSpace = max(anchorY - shadowPad, 0.0)
        }
        
        // First, we don't want to make the drop down larger than the space needed to display all of its content. So we limit its size to the theoretical maximum space it would need to display all of its content
        // Second, we don't want the drop down larger than the available space in the superview. So we cap its size at the available vertical space.
        let height = min(min(heightSpecifiedForNumberOfRows, heightNeededToDisplayAllRows), availableSpace)
        
        let maxOffset = max(dropDownTableView.contentSize.height - height, 0)
        
        if autoscrollBehavior == .always || (autoscrollBehavior == .firstOpen && !didAutoScroll) {
            if let indexPath = dropDownDataSource?.firstSelectedIndexPath(identifier: identifier),
               indexPath.section < dropDownTableView.numberOfSections,
               indexPath.row < dropDownTableView.numberOfRows(inSection: indexPath.section) {
                let rect = dropDownTableView.rectForRow(at: indexPath)
                var offset = rect.midY - (height / 2.0)
                offset = max(min(offset, maxOffset), 0)
                dropDownTableView.setContentOffset(CGPoint(x: 0, y: offset), animated: false)
                didAutoScroll = true
            }
        }
        
        if self.direction == .up, !didAutoScroll {
            let bottomOffset = maxOffset
            dropDownTableView.setContentOffset(CGPoint(x: 0, y: bottomOffset), animated: false)
        }
        
        UIView.animate(
            withDuration: animated ? LocalConstant.showDuration : 0.0,
            delay: 0,
            usingSpringWithDamping: LocalConstant.showDamping,
            initialSpringVelocity: LocalConstant.showInitialVelocity,
            options: [.curveEaseInOut, .beginFromCurrentState],
            animations: { [weak self] in
                guard let self else { return }

                if self.direction == .down {
                    self.frame.size = CGSize(width: self.dropDownViewWidth, height: height)
                }
                else {
                    self.frame = CGRect(
                        x: self.frame.minX,
                        y: viewPositionReference.minY - self.dropDownViewOffset - height,
                        width: self.dropDownViewWidth,
                        height: height
                    )
                }

                dropDownTableView.frame.size = CGSize(width: self.dropDownViewWidth, height: height)
            },
            completion: nil
        )
    }

    /// Hides DropDownMenu
    func hideDropDown(animated: Bool) {
        guard isDown else { return }
        
        isDown = false
        
        let originY: CGFloat
        if let viewPositionReference {
            if direction == .down {
                originY = viewPositionReference.maxY + dropDownViewOffset
            }
            else {
                originY = viewPositionReference.minY - dropDownViewOffset
            }
        }
        else {
            originY = frame.minY
        }
        
        UIView.animate(
            withDuration: animated ? LocalConstant.hideDuration : 0.0,
            delay: 0,
            usingSpringWithDamping: LocalConstant.hideDamping,
            initialSpringVelocity: LocalConstant.hideInitialVelocity,
            options: [.curveLinear],
            animations: { [weak self] in
                guard let self else { return }

                if self.direction == .up {
                    self.frame.origin.y = originY
                }
                self.frame.size = CGSize(width: self.dropDownViewWidth, height: 0)
                self.dropDownTableView?.frame.size = CGSize(width: self.dropDownViewWidth, height: 0)
            },
            completion: nil
        )
    }
}
