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

private final class TestPresentationController: UIPresentationController {
    func simulateDismissal() {
        delegate?.presentationControllerDidDismiss?(self)
    }
}

private class TestPresentedViewController: UIViewController {
    private(set) var testPresentationController: TestPresentationController?
    
    func prepareForPresentation(by presenter: UIViewController) {
        testPresentationController = TestPresentationController(
            presentedViewController: self,
            presenting: presenter
        )
    }
    
    override var presentationController: UIPresentationController? {
        testPresentationController ?? super.presentationController
    }
    
    func simulateDismissal() {
        testPresentationController?.simulateDismissal()
    }
}

private final class TestPresenterViewController: UIViewController {
    private(set) var presentedControllers: [UIViewController] = []
    
    override func present(
        _ viewControllerToPresent: UIViewController,
        animated flag: Bool,
        completion: (() -> Void)? = nil
    ) {
        presentedControllers.append(viewControllerToPresent)
        if let testController = viewControllerToPresent as? TestPresentedViewController {
            testController.prepareForPresentation(by: self)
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
    
    private func makeEnvironment() -> PresentationTestEnvironment {
        let stack = PresentationStackStub()
        let dispatcher = MainQueueDispatcherStub()
        let presenter = TestPresenterViewController()
        presenter.loadViewIfNeeded()
        
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = presenter
        window.makeKeyAndVisible()
        
        stack.add(presenter)
        
        let manager = PresentationManager(
            presenterStack: stack,
            dispatcher: dispatcher
        )
        
        return PresentationTestEnvironment(
            stack: stack,
            dispatcher: dispatcher,
            presenter: presenter,
            presenterWindow: window,
            manager: manager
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
            
            // BUG testQueueAdvancesAfterDismissal(): XCTAssertEqual failed: ("2") is not equal to ("1")
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)
            // BUG testQueueAdvancesAfterDismissal(): XCTAssertTrue failed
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

            // BUG testEnqueueWithForceToFrontPresentsPriorityNext(): XCTAssertTrue failed
            XCTAssertTrue(env.manager.currentPresentedViewController === first)
            // BUG testEnqueueWithForceToFrontPresentsPriorityNext(): XCTAssertEqual failed: ("3") is not equal to ("1")
            XCTAssertEqual(env.presenter.presentedControllers.count, 1)

            first.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            XCTAssertTrue(env.manager.currentPresentedViewController === priority)
            // BUG testEnqueueWithForceToFrontPresentsPriorityNext(): XCTAssertEqual failed: ("3") is not equal to ("2")
            XCTAssertEqual(env.presenter.presentedControllers.count, 2)

            priority.simulateDismissal()
            env.dispatcher.runScheduledTasks()

            // BUG testEnqueueWithForceToFrontPresentsPriorityNext(): XCTAssertTrue failed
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
}
