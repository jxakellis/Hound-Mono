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

    deinit {
        NotificationCenter.default.removeObserver(self)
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
        updateScrollViewInsets()
        // Reset the content offset so the top of the contelont is aligned exactly with the safe area top when the view first appears.
        // This avoids the scroll view appearing already scrolled down due to system adjustments when the inset is changed.
        scrollView.contentOffset.y = -view.safeAreaInsets.top
    }

    // MARK: - Functions

    func scrollDescendantViewToVisibleIfNeeded(
        _ targetView: UIView,
        verticalPadding: CGFloat = Constant.Constraint.Spacing.absoluteVertInset
    ) {
        // Convert the target view's frame to the scrollView's coordinate system
        // and add padding so a bit of space is shown above and below the view when
        // scrolled into position.
        let targetRect = containerView.convert(targetView.frame, from: targetView.superview)
        let paddedRect = targetRect.insetBy(dx: 0, dy: -verticalPadding)

        // Determine the currently visible region of the scroll view. The bounds
        // do not take content insets into account so we manually adjust for them
        // to avoid treating areas under the keyboard (or other insets) as
        // visible.
        var visibleRect = CGRect(origin: scrollView.contentOffset, size: scrollView.bounds.size)
        visibleRect.origin.y += scrollView.contentInset.top
        visibleRect.size.height -= (scrollView.contentInset.top + scrollView.contentInset.bottom)

        var newOffsetY = scrollView.contentOffset.y

        // If the padded rect extends below the visible region, scroll so that its
        // bottom edge is just inside the visible area. This ensures the entire
        // view is visible rather than just aligning its top edge.
        if paddedRect.maxY > visibleRect.maxY {
            newOffsetY += paddedRect.maxY - visibleRect.maxY
        }
        // If the padded rect extends above the visible region, scroll upward so
        // the top edge is visible.
        else if paddedRect.minY < visibleRect.minY {
            newOffsetY -= visibleRect.minY - paddedRect.minY
        } else {
            return
        }

        // Clamp the new offset within the scroll view's scrollable range.
        let minOffsetY = -scrollView.contentInset.top
        let maxOffsetY = scrollView.contentSize.height - scrollView.bounds.height + scrollView.contentInset.bottom
        let clampedOffsetY = max(minOffsetY, min(newOffsetY, maxOffsetY))

        scrollView.setContentOffset(CGPoint(x: scrollView.contentOffset.x, y: clampedOffsetY), animated: true)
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
