//
//  HoundScrollViewController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class HoundScrollViewController: HoundViewController {
    // MARK: - Elements

    let scrollView: HoundScrollView = {
        let scrollView = HoundScrollView()
        scrollView.onlyScrollIfBigger()
        // Disable automatic adjustments so contentInset.top can be manually
        // managed without the system adding an additional safe area inset.
        scrollView.contentInsetAdjustmentBehavior = .never
        return scrollView
    }()

    let containerView: HoundView = .init()

    // MARK: - Properties

    private var baseBottomContentInset: CGFloat = 0
    private var currentKeyboardHeight: CGFloat = 0

    // MARK: - Main

    override func viewDidLoad() {
        super.viewDidLoad()
        addSubViews()
        setupConstraints()

        scrollView.dismissKeyboardOnTap(delegate: self)
        scrollView.keyboardDismissMode = .interactive

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        baseBottomContentInset = calculateBaseBottomContentInset()
        updateScrollViewInsets()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        // Set the top content inset so the scroll view's content initially starts just below the safe area (e.g., under the notch or status bar).
        scrollView.contentInset.top = view.safeAreaInsets.top
        // Safe area changes (such as when presenting or dismissing) can alter
        // the visible height of elements anchored to the bottom of the view
        // like floating buttons. Recalculate the base bottom inset so content
        // can scroll fully above those elements whenever the safe area changes.
        baseBottomContentInset = calculateBaseBottomContentInset()
        updateScrollViewInsets()
        // Reset the content offset so the top of the contelont is aligned exactly with the safe area top when the view first appears.
        // This avoids the scroll view appearing already scrolled down due to system adjustments when the inset is changed.
        scrollView.contentOffset.y = -view.safeAreaInsets.top
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Functions

    func scrollDescendantViewToVisibleIfNeeded(
        _ targetView: UIView,
        verticalPadding: CGFloat = Constant.Constraint.Spacing.absoluteVertInset
    ) {
        // Translate the target view's bounds into the scroll view's coordinate
        // space and expand it so a small margin is shown around the view when
        // brought into focus.
        var paddedRect = targetView.convert(targetView.bounds, to: containerView)
        paddedRect = paddedRect.insetBy(dx: 0, dy: -verticalPadding)

        // Determine the portion of the scroll view that is currently visible,
        // accounting for any existing content insets.
        var visibleRect = CGRect(origin: scrollView.contentOffset, size: scrollView.bounds.size)
        visibleRect.origin.y += scrollView.contentInset.top
        visibleRect.size.height -= scrollView.contentInset.top + scrollView.contentInset.bottom

        // Exit early if the padded rectangle is already fully visible.
        guard paddedRect.maxY > visibleRect.maxY || paddedRect.minY < visibleRect.minY else { return }

        // Adjust the proposed content offset so that the entire padded rectangle
        // fits within the visible region.
        var offsetY = scrollView.contentOffset.y
        if paddedRect.maxY > visibleRect.maxY {
            offsetY += paddedRect.maxY - visibleRect.maxY
        }
        else if paddedRect.minY < visibleRect.minY {
            offsetY -= visibleRect.minY - paddedRect.minY
        }

        // Constrain the final offset to the scroll view's scrollable range.
        let minOffsetY = -scrollView.contentInset.top
        let maxOffsetY = scrollView.contentSize.height - scrollView.bounds.height + scrollView.contentInset.bottom
        offsetY = max(minOffsetY, min(offsetY, maxOffsetY))

        scrollView.setContentOffset(CGPoint(x: scrollView.contentOffset.x, y: offsetY), animated: true)
    }

    func calculateBaseBottomContentInset() -> CGFloat {
        view.safeAreaInsets.bottom
    }

    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        currentKeyboardHeight = frame.height - view.safeAreaInsets.bottom + Constant.Constraint.Spacing.absoluteVertInset
        updateScrollViewInsets()
        if let responder = view.findFirstResponder() {
            scrollDescendantViewToVisibleIfNeeded(responder)
        }
    }

    @objc private func keyboardWillHide(_: Notification) {
        currentKeyboardHeight = 0
        updateScrollViewInsets()
    }

    private func updateScrollViewInsets() {
        let inset = max(baseBottomContentInset, currentKeyboardHeight)
        if scrollView.contentInset.bottom != inset {
            scrollView.contentInset.bottom = inset
            scrollView.verticalScrollIndicatorInsets.bottom = inset
        }
    }

    // MARK: - Setup

    override func addSubViews() {
        view.addSubview(scrollView)
        scrollView.addSubview(containerView)
    }

    override func setupConstraints() {
        scrollView.snp.makeConstraints { make in
            make.edges.equalTo(view.snp.edges)
        }

        containerView.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide.snp.top)
            make.bottom.equalTo(scrollView.contentLayoutGuide.snp.bottom)
            make.horizontalEdges.equalTo(scrollView.contentLayoutGuide.snp.horizontalEdges)
            make.width.equalTo(scrollView.frameLayoutGuide.snp.width)
        }
    }
}
