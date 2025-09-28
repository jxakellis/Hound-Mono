//
//  PresentationManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import UIKit
import XCTest

private final class MainQueueDispatcherStub: MainQueueDispatching {
    struct ScheduledTask {
        let delay: TimeInterval
        let work: () -> Void
    }
    
    private(set) var scheduled: [ScheduledTask] = []
    
    func execute(_ work: @escaping () -> Void) {
        work()
    }
    
    func execute(after delay: TimeInterval, _ work: @escaping () -> Void) {
        scheduled.append(ScheduledTask(delay: delay, work: work))
    }
    
    func runScheduledTasks() {
        let tasks = scheduled
        scheduled.removeAll()
        tasks.forEach { $0.work() }
    }
}

private final class PresentationStackStub: PresentationStacking {
    private(set) var presenters: [UIViewController] = []

    var live: [UIViewController] { presenters }
    var last: UIViewController? { presenters.last }
    
    func add(_ vc: UIViewController) {
        remove(vc)
        presenters.append(vc)
    }
    
    func remove(_ vc: UIViewController) {
        presenters.removeAll { $0 === vc }
    }
    
    @discardableResult func clean() -> Int { 0 }
}

private protocol SimulatedPresentable: AnyObject {
    var onSimulatedDismiss: (() -> Void)? { get set }
    func prepareForPresentation(by presenter: UIViewController)
    func overridePresentingViewController(_ presenter: UIViewController?)
    func overridePresentedViewController(_ viewController: UIViewController?)
    func simulateDismissal()
}

private final class TestPresentationController: UIPresentationController {
    var onDidDismiss: (() -> Void)?

    func simulateDismissal() {
        delegate?.presentationControllerDidDismiss?(self)
        onDidDismiss?()
    }
}

private class TestPresentedViewController: UIViewController, SimulatedPresentable {
    private(set) var testPresentationController: TestPresentationController?
    private weak var simulatedPresentingViewController: UIViewController?
    private weak var simulatedPresentedViewController: UIViewController?
    var onSimulatedDismiss: (() -> Void)?

    func prepareForPresentation(by presenter: UIViewController) {
        overridePresentingViewController(presenter)

        let controller = TestPresentationController(
            presentedViewController: self,
            presenting: presenter
        )
        testPresentationController = controller
        controller.onDidDismiss = { [weak self] in
            self?.onSimulatedDismiss?()
        }
    }

    override var presentationController: UIPresentationController? {
        testPresentationController ?? super.presentationController
    }

    override var presentingViewController: UIViewController? {
        simulatedPresentingViewController ?? super.presentingViewController
    }

    override var presentedViewController: UIViewController? {
        simulatedPresentedViewController ?? super.presentedViewController
    }

    func overridePresentingViewController(_ presenter: UIViewController?) {
        simulatedPresentingViewController = presenter
    }

    func overridePresentedViewController(_ viewController: UIViewController?) {
        if let existing = simulatedPresentedViewController as? TestPresentedViewController,
           existing !== viewController {
            existing.overridePresentingViewController(nil)
        }
        simulatedPresentedViewController = viewController
        if let presented = viewController as? TestPresentedViewController {
            presented.overridePresentingViewController(self)
        }
    }

    func simulateDismissal() {
        testPresentationController?.simulateDismissal()
        overridePresentingViewController(nil)
        overridePresentedViewController(nil)
    }
}

private final class TrackingPresentedViewController: TestPresentedViewController {
    private(set) var dismissCallCount = 0
    private(set) var lastDismissAnimated: Bool?

    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        dismissCallCount += 1
        lastDismissAnimated = flag
        overridePresentedViewController(nil)
        completion?()
    }
}

private class TestHoundAlertController: HoundAlertController, SimulatedPresentable {
    private(set) var testPresentationController: TestPresentationController?
    private weak var simulatedPresentingViewController: UIViewController?
    private weak var simulatedPresentedViewController: UIViewController?
    var onSimulatedDismiss: (() -> Void)?
    private(set) var dismissCallCount = 0
    private(set) var lastDismissAnimated: Bool?

    override init(title: String? = nil, message: String? = nil) {
        super.init(title: title, message: message)
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override var presentationController: UIPresentationController? {
        testPresentationController ?? super.presentationController
    }

    override var presentingViewController: UIViewController? {
        simulatedPresentingViewController ?? super.presentingViewController
    }

    override var presentedViewController: UIViewController? {
        simulatedPresentedViewController ?? super.presentedViewController
    }

    func prepareForPresentation(by presenter: UIViewController) {
        overridePresentingViewController(presenter)
        let controller = TestPresentationController(
            presentedViewController: self,
            presenting: presenter
        )
        testPresentationController = controller
        controller.onDidDismiss = { [weak self] in
            self?.onSimulatedDismiss?()
        }
    }

    func overridePresentingViewController(_ presenter: UIViewController?) {
        simulatedPresentingViewController = presenter
    }

    func overridePresentedViewController(_ viewController: UIViewController?) {
        if let existing = simulatedPresentedViewController,
           existing !== viewController,
           let simulated = existing as? SimulatedPresentable {
            simulated.overridePresentingViewController(nil)
        }
        simulatedPresentedViewController = viewController
        if let presented = viewController as? SimulatedPresentable {
            presented.overridePresentingViewController(self)
        }
    }

    func simulateDismissal() {
        testPresentationController?.simulateDismissal()
        testPresentationController = nil
        overridePresentingViewController(nil)
        overridePresentedViewController(nil)
    }

    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        dismissCallCount += 1
        lastDismissAnimated = flag
        simulateDismissal()
        completion?()
    }
}

private final class FetchingAlertControllerStub: TestHoundAlertController, FetchingInformationAlertControlling {}

private final class TestPresenterViewController: UIViewController {
    private(set) var presentedControllers: [UIViewController] = []
    private weak var simulatedPresentedController: UIViewController?

    override var presentedViewController: UIViewController? {
        simulatedPresentedController ?? super.presentedViewController
    }

    private func setPresentedController(_ viewController: UIViewController?) {
        guard let viewController else {
            clearPresentedController(simulatedPresentedController)
            return
        }
        if let current = simulatedPresentedController, current !== viewController {
            clearPresentedController(current)
        }
        simulatedPresentedController = viewController
    }

    private func clearPresentedController(_ controller: UIViewController?) {
        guard let controller else { return }
        if controller.parent === self {
            controller.willMove(toParent: nil)
            controller.removeFromParent()
            controller.didMove(toParent: nil)
        }
        if let presented = controller as? SimulatedPresentable {
            presented.overridePresentingViewController(nil)
            presented.overridePresentedViewController(nil)
        }
        if simulatedPresentedController === controller {
            simulatedPresentedController = nil
        }
    }

    func simulatePresenterDismissal() {
        clearPresentedController(simulatedPresentedController)
    }

    func simulateExternalPresentation(_ viewController: UIViewController & SimulatedPresentable) {
        addChild(viewController)
        setPresentedController(viewController)
        viewController.didMove(toParent: self)
        viewController.prepareForPresentation(by: self)
        viewController.onSimulatedDismiss = { [weak self, weak viewController] in
            guard let self else { return }
            self.clearPresentedController(viewController)
        }
    }

    override func present(
        _ viewControllerToPresent: UIViewController,
        animated flag: Bool,
        completion: (() -> Void)? = nil
    ) {
        presentedControllers.append(viewControllerToPresent)
        addChild(viewControllerToPresent)
        setPresentedController(viewControllerToPresent)
        viewControllerToPresent.didMove(toParent: self)
        if let simulated = viewControllerToPresent as? SimulatedPresentable {
            simulated.prepareForPresentation(by: self)
            simulated.onSimulatedDismiss = { [weak self, weak viewControllerToPresent] in
                guard let self else { return }
                self.clearPresentedController(viewControllerToPresent)
            }
        }
        completion?()
    }
}

private struct PresentationTestEnvironment {
    let stack: PresentationStackStub
    let dispatcher: MainQueueDispatcherStub
    let presenter: TestPresenterViewController
    let presenterWindow: UIWindow
    let manager: PresentationManager
    let fetching: FetchingAlertControllerStub
}

final class PresentationManagerTests: XCTestCase {
    
    private func performOnMain(_ work: @escaping () -> Void) {
        let expectation = expectation(description: "Execute on main queue")
        DispatchQueue.main.async {
            work()
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    private func makeEnvironment(addPresenterToStack: Bool = true) -> PresentationTestEnvironment {
        let stack = PresentationStackStub()
        let dispatcher = MainQueueDispatcherStub()
        let presenter = TestPresenterViewController()
        presenter.loadViewIfNeeded()

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = presenter
        window.makeKeyAndVisible()

        if addPresenterToStack {
            stack.add(presenter)
        }

        let fetching = FetchingAlertControllerStub()

        let manager = PresentationManager(
            presenterStack: stack,
            dispatcher: dispatcher,
            fetchingAlertController: fetching
        )

        return PresentationTestEnvironment(
            stack: stack,
            dispatcher: dispatcher,
            presenter: presenter,
            presenterWindow: window,
            manager: manager,
            fetching: fetching
        )
    }
    
    func testEnqueuePresentsImmediatelyWhenPresenterAvailable() {
        performOnMain {
            let env = self.makeEnvironment()
            let controller = TestPresentedViewController()
            
            env.manager.enqueueViewController(controller)
            
            XCTAssertTrue(env.presenter.presentedControllers.contains { $0 === controller })
            XCTAssertTrue(env.manager.currentPresentedViewController === controller)
        }
    }
    
    func testQueueAdvancesAfterDismissal() {
        performOnMain {
            let env = self.makeEnvironment()
            let first = TestPresentedViewController()
            let second = TestPresentedViewController()
            
            env.manager.enqueueViewController(first)
            env.manager.enqueueViewController(second)

            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
            XCTAssertTrue(env.manager.currentPresentedViewController === first)
            
            first.simulateDismissal()
            env.dispatcher.runScheduledTasks()
            
            XCTAssertEqual(env.presenter.presentedControllers.count, 2)
            XCTAssertTrue(env.manager.currentPresentedViewController === second)
        }
    }
    
    func testEnqueuePreventsDuplicateInstances() {
        performOnMain {
            let env = self.makeEnvironment()
            let controller = TestPresentedViewController()
            
            env.manager.enqueueViewController(controller)
            env.manager.enqueueViewController(controller)
            
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
            
            controller.simulateDismissal()
            env.dispatcher.runScheduledTasks()
            
            XCTAssertNil(env.manager.currentPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
        }
    }
    
    func testNotifyDismissalAdvancesQueue() {
        performOnMain {
            let env = self.makeEnvironment()
            let first = TestPresentedViewController()
            let second = TestPresentedViewController()
            
            env.manager.enqueueViewController(first)
            env.manager.enqueueViewController(second)

            env.presenter.simulatePresenterDismissal()
            env.manager.notifyDismissal(of: first)

            XCTAssertEqual(env.presenter.presentedControllers.count, 2)
            XCTAssertTrue(env.manager.currentPresentedViewController === second)
        }
    }
    
    func testDismissToViewControllerEnqueuesWhenMissing() {
        performOnMain {
            let env = self.makeEnvironment()
            
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: TestPresentedViewController.self,
                barrier: nil,
                animated: false,
                completion: nil
            )
            
            XCTAssertTrue(env.manager.currentPresentedViewController is TestPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
        }
    }
    
    func testDismissToViewControllerWhenAlreadyPresentCallsCompletion() {
        performOnMain {
            let env = self.makeEnvironment()
            let controller = TestPresentedViewController()
            env.manager.enqueueViewController(controller)
            
            var completionCalled = false
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: TestPresentedViewController.self,
                barrier: nil,
                animated: true
            ) {
                completionCalled = true
            }
            
            XCTAssertTrue(completionCalled)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
        }
    }

    func testEnqueueWithForceToFrontPresentsPriorityNext() {
        performOnMain {
            let env = self.makeEnvironment()
            let first = TestPresentedViewController()
            let second = TestPresentedViewController()
            let priority = TestPresentedViewController()

            env.manager.enqueueViewController(first)
            env.manager.enqueueViewController(second)
            env.manager.enqueueViewController(priority, forceToFront: true)

            XCTAssertTrue(env.manager.currentPresentedViewController === first)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)

            first.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === priority)
            XCTAssertEqual(env.presenter.presentedControllers.count, 2)

            priority.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === second)
            XCTAssertEqual(env.presenter.presentedControllers.count, 3)
        }
    }

    func testDismissToViewControllerRespectsBarrier() {
        performOnMain {
            let env = self.makeEnvironment()

            final class BarrierViewController: TestPresentedViewController {}

            let barrier = BarrierViewController()
            env.manager.enqueueViewController(barrier)

            XCTAssertTrue(env.manager.currentPresentedViewController === barrier)

            var completionCalled = false
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: TestPresentedViewController.self,
                barrier: BarrierViewController.self,
                animated: true
            ) {
                completionCalled = true
            }

            XCTAssertTrue(completionCalled)
            XCTAssertTrue(env.manager.currentPresentedViewController === barrier)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)

            barrier.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertNil(env.manager.currentPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
        }
    }

    func testIsViewControllerEnqueuedHandlesCurrentAndQueuedControllers() {
        let backgroundExpectation = expectation(description: "Background enqueue lookup")

        final class CurrentViewController: TestPresentedViewController {}
        final class QueuedViewController: TestPresentedViewController {}
        final class MissingViewController: TestPresentedViewController {}

        var environment: PresentationTestEnvironment?

        performOnMain {
            let env = self.makeEnvironment()

            let current = CurrentViewController()
            env.manager.enqueueViewController(current)

            let queued = QueuedViewController()
            env.manager.enqueueViewController(queued)

            environment = env
        }

        guard let environment else {
            XCTFail("Failed to create presentation test environment")
            return
        }

        let manager = environment.manager

        DispatchQueue.global().async {
            XCTAssertTrue(manager.isViewControllerEnqueued(CurrentViewController.self))
            XCTAssertTrue(manager.isViewControllerEnqueued(QueuedViewController.self))
            XCTAssertFalse(manager.isViewControllerEnqueued(MissingViewController.self))
            backgroundExpectation.fulfill()
        }

        wait(for: [backgroundExpectation], timeout: 1.0)
    }

    func testDismissToViewControllerWhenExistingTargetAlreadyVisible() {
        performOnMain {
            let env = self.makeEnvironment()
            let existingTarget = TrackingPresentedViewController()

            env.presenter.simulateExternalPresentation(existingTarget)

            var completionCallCount = 0
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: TrackingPresentedViewController.self,
                barrier: nil,
                animated: true
            ) {
                completionCallCount += 1
            }

            XCTAssertEqual(existingTarget.dismissCallCount, 0)
            XCTAssertEqual(completionCallCount, 1)
            XCTAssertTrue(env.presenter.presentedViewController === existingTarget)
            XCTAssertNil(env.manager.currentPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 0)
        }
    }

    func testDismissToViewControllerDismissesExistingTargetInHierarchy() {
        performOnMain {
            let env = self.makeEnvironment()
            let target = TrackingPresentedViewController()
            env.presenter.simulateExternalPresentation(target)

            let top = TestPresentedViewController()
            target.overridePresentedViewController(top)
            top.prepareForPresentation(by: target)

            var completionCallCount = 0
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: TrackingPresentedViewController.self,
                barrier: nil,
                animated: false
            ) {
                completionCallCount += 1
            }

            XCTAssertEqual(target.dismissCallCount, 1)
            XCTAssertFalse(target.lastDismissAnimated ?? true)
            XCTAssertEqual(completionCallCount, 1)
        }
    }

    func testEnqueuePreventsExclusiveDuplicateTypes() {
        performOnMain {
            final class ExclusiveViewController: TestPresentedViewController, PresentationQueueExclusive {}

            let env = self.makeEnvironment()
            let first = ExclusiveViewController()
            let followUp = TestPresentedViewController()
            let duplicate = ExclusiveViewController()

            env.manager.enqueueViewController(first)
            env.manager.enqueueViewController(followUp)
            env.manager.enqueueViewController(duplicate)

            XCTAssertTrue(env.manager.currentPresentedViewController === first)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)

            first.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === followUp)
            XCTAssertEqual(env.presenter.presentedControllers.count, 2)
            XCTAssertFalse(env.presenter.presentedControllers.contains { $0 === duplicate })

            followUp.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertNil(env.manager.currentPresentedViewController)
        }
    }

    func testEnqueuePreventsDuplicateSystemViewControllers() {
        performOnMain {
            let env = self.makeEnvironment()

            let share = UIActivityViewController(activityItems: ["value"], applicationActivities: nil)
            let shareDuplicate = UIActivityViewController(activityItems: ["value-2"], applicationActivities: nil)

            let initialCount = env.presenter.presentedControllers.count
            env.manager.enqueueViewController(share)
            XCTAssertEqual(env.presenter.presentedControllers.count, initialCount + 1)
            XCTAssertTrue(env.manager.currentPresentedViewController === share)

            env.manager.enqueueViewController(shareDuplicate)
            XCTAssertEqual(env.presenter.presentedControllers.count, initialCount + 1)
            XCTAssertFalse(env.presenter.presentedControllers.contains { $0 === shareDuplicate })

            env.manager.notifyDismissal(of: share)

            let picker = UIImagePickerController()
            let pickerDuplicate = UIImagePickerController()

            let beforePickerCount = env.presenter.presentedControllers.count
            env.manager.enqueueViewController(picker)
            XCTAssertEqual(env.presenter.presentedControllers.count, beforePickerCount + 1)
            XCTAssertTrue(env.manager.currentPresentedViewController === picker)

            env.manager.enqueueViewController(pickerDuplicate)
            XCTAssertEqual(env.presenter.presentedControllers.count, beforePickerCount + 1)
            XCTAssertFalse(env.presenter.presentedControllers.contains { $0 === pickerDuplicate })

            env.manager.notifyDismissal(of: picker)

            let datePicker = DatePickerSheetVC()
            let datePickerDuplicate = DatePickerSheetVC()

            let beforeDatePickerCount = env.presenter.presentedControllers.count
            env.manager.enqueueViewController(datePicker)
            XCTAssertEqual(env.presenter.presentedControllers.count, beforeDatePickerCount + 1)
            XCTAssertTrue(env.manager.currentPresentedViewController === datePicker)

            env.manager.enqueueViewController(datePickerDuplicate)
            XCTAssertEqual(env.presenter.presentedControllers.count, beforeDatePickerCount + 1)
            XCTAssertFalse(env.presenter.presentedControllers.contains { $0 === datePickerDuplicate })

            env.manager.notifyDismissal(of: datePicker)
        }
    }

    func testEnqueueExclusiveDuplicateInsideNavigationStackIsPrevented() {
        performOnMain {
            final class ExclusiveViewController: TestPresentedViewController, PresentationQueueExclusive {}

            let env = self.makeEnvironment()
            let exclusive = ExclusiveViewController()
            let navigation = UINavigationController(rootViewController: exclusive)

            env.manager.enqueueViewController(navigation)

            XCTAssertTrue(env.manager.currentPresentedViewController === navigation)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)

            let duplicate = ExclusiveViewController()
            env.manager.enqueueViewController(duplicate)

            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
            XCTAssertFalse(env.presenter.presentedControllers.contains { $0 === duplicate })
        }
    }

    func testPresentNextRetriesWhenPresenterUnavailable() {
        performOnMain {
            let env = self.makeEnvironment()
            let blocking = TestPresentedViewController()
            env.presenter.simulateExternalPresentation(blocking)

            let queued = TestPresentedViewController()
            env.manager.enqueueViewController(queued)

            XCTAssertEqual(env.dispatcher.scheduled.count, 1)
            if let scheduled = env.dispatcher.scheduled.first {
                XCTAssertEqual(scheduled.delay, 0.05, accuracy: 0.0001)
            }
            XCTAssertNil(env.manager.currentPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 0)

            env.presenter.simulatePresenterDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === queued)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
        }
    }

    func testDismissToViewControllerWhenTargetQueuedCallsCompletion() {
        performOnMain {
            final class QueuedTargetViewController: TestPresentedViewController {}

            let env = self.makeEnvironment()
            let current = TestPresentedViewController()
            let queuedTarget = QueuedTargetViewController()

            env.manager.enqueueViewController(current)
            env.manager.enqueueViewController(queuedTarget)

            var completionCount = 0
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: QueuedTargetViewController.self,
                barrier: nil,
                animated: true
            ) {
                completionCount += 1
            }

            XCTAssertEqual(completionCount, 1)
            XCTAssertTrue(env.manager.currentPresentedViewController === current)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)

            current.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === queuedTarget)
        }
    }

    func testBeginAndEndFetchingIndicatorLifecycle() {
        performOnMain {
            let env = self.makeEnvironment()

            env.manager.beginFetchingInformationIndicator()

            XCTAssertTrue(env.manager.currentPresentedViewController === env.fetching)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
            XCTAssertEqual(env.fetching.dismissCallCount, 0)

            var completionCount = 0
            env.manager.endFetchingInformationIndicator {
                completionCount += 1
            }

            XCTAssertEqual(env.fetching.dismissCallCount, 1)
            XCTAssertTrue(env.fetching.lastDismissAnimated ?? false)
            XCTAssertEqual(completionCount, 1)
            XCTAssertNil(env.manager.currentPresentedViewController)
        }
    }

    func testEndFetchingIndicatorWhenStillQueuedPreventsPresentation() {
        performOnMain {
            let env = self.makeEnvironment()
            let blocking = TestPresentedViewController()
            env.presenter.simulateExternalPresentation(blocking)

            env.manager.beginFetchingInformationIndicator()
            XCTAssertEqual(env.dispatcher.scheduled.count, 1)

            env.manager.endFetchingInformationIndicator()

            XCTAssertEqual(env.fetching.dismissCallCount, 0)

            env.presenter.simulatePresenterDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertNil(env.manager.currentPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 0)
            XCTAssertFalse(env.manager.isViewControllerEnqueued(FetchingAlertControllerStub.self))
        }
    }

    func testDismissToViewControllerWhenNoPresenterDefersUntilPresenterAvailable() {
        performOnMain {
            let env = self.makeEnvironment(addPresenterToStack: false)

            var completionCallCount = 0
            env.manager.dismissToViewControllerIfNotPresentingOrQueued(
                target: TestPresentedViewController.self,
                barrier: nil,
                animated: false
            ) {
                completionCallCount += 1
            }

            XCTAssertEqual(completionCallCount, 1)
            XCTAssertNil(env.manager.currentPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 0)
            XCTAssertEqual(env.dispatcher.scheduled.count, 1)

            env.manager.addGlobalPresenterToStack(env.presenter)
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController is TestPresentedViewController)
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
        }
    }

    func testEnqueueCriticalAlertControllerReplacesExistingAlerts() {
        performOnMain {
            let env = self.makeEnvironment()

            let regularAlert = TestHoundAlertController()
            env.manager.enqueueViewController(regularAlert)

            let queuedAlert = TestHoundAlertController()
            env.manager.enqueueViewController(queuedAlert)

            let trailing = TestPresentedViewController()
            env.manager.enqueueViewController(trailing)

            XCTAssertTrue(env.manager.currentPresentedViewController === regularAlert)

            let critical = TestHoundAlertController()
            env.manager.enqueueCriticalAlertController(critical)

            XCTAssertEqual(regularAlert.dismissCallCount, 1)
            XCTAssertTrue(env.manager.currentPresentedViewController === critical)
            XCTAssertTrue(env.presenter.presentedControllers.contains { $0 === critical })
            XCTAssertFalse(env.presenter.presentedControllers.contains { $0 === queuedAlert })

            critical.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === trailing)
        }
    }
}
