//
//  TimeZoneManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import UIKit
import XCTest

private final class NotificationCenterStub: NotificationCenterObserving {
    
    private final class ObserverToken: NSObject {
        let handler: @Sendable (Notification) -> Void
        init(handler: @escaping @Sendable (Notification) -> Void) { self.handler = handler }
    }
    
    private(set) var postedNames: [NSNotification.Name] = []
    private var observers: [ObserverToken] = []
    
    func addObserver(
        forName name: NSNotification.Name?,
        object obj: Any?,
        queue: OperationQueue?,
        using block: @escaping @Sendable (Notification) -> Void
    ) -> NSObjectProtocol {
        let token = ObserverToken(handler: block)
        observers.append(token)
        return token
    }
    
    func removeObserver(_ observer: NSObjectProtocol) {
        observers.removeAll { $0 === observer }
    }
    
    func post(name: NSNotification.Name, object: Any?) {
        postedNames.append(name)
    }
}

private final class DeviceTimeZoneSyncServiceStub: DeviceTimeZoneSyncing {
    private(set) var updateCallCount = 0
    
    func updateDeviceTimeZoneOnServer() {
        updateCallCount += 1
    }
    
    func reset() {
        updateCallCount = 0
    }
}

private final class PresentationManagerStub: TimeZonePresentationManaging {
    var isMainInterfaceLoaded: Bool = false
    private(set) var enqueuedViewControllers: [UIViewController] = []
    private(set) var dismissCallCount = 0
    
    func enqueue(viewController: UIViewController) {
        enqueuedViewControllers.append(viewController)
    }
    
    func dismissToServerSync() {
        dismissCallCount += 1
    }
}

private final class TimeZoneTimerStub: TimeZoneTimer {
    private(set) var invalidateCallCount = 0
    var handler: ((TimeZoneTimer) -> Void)?
    
    var isInvalidated: Bool { invalidateCallCount > 0 }
    
    func fire() {
        guard isInvalidated == false else { return }
        handler?(self)
    }
    
    func invalidate() {
        invalidateCallCount += 1
    }
}

private final class TimerSchedulerStub: TimeZoneTimerScheduling {
    private(set) var createdTimers: [TimeZoneTimerStub] = []
    private(set) var addedTimers: [TimeZoneTimerStub] = []
    private(set) var scheduledIntervals: [TimeInterval] = []
    
    func makeRepeatingTimer(interval: TimeInterval, handler: @escaping (TimeZoneTimer) -> Void) -> TimeZoneTimer {
        scheduledIntervals.append(interval)
        let timer = TimeZoneTimerStub()
        timer.handler = handler
        createdTimers.append(timer)
        return timer
    }
    
    func addToRunLoop(timer: TimeZoneTimer) {
        guard let timer = timer as? TimeZoneTimerStub else { return }
        addedTimers.append(timer)
    }
}

private final class ReloadLabelStub: TimeZoneReloadMessageDisplaying {
    private(set) var recordedTexts: [String?] = []
    var text: String? {
        didSet { recordedTexts.append(text) }
    }
}

private final class ReloadAlertFactoryStub: TimeZoneReloadAlertCreating {
    private(set) var createdAlerts: [TimeZoneReloadAlert] = []
    private(set) var lastLabel: ReloadLabelStub?
    
    func makeReloadAlert(initialCountdown: Int) -> TimeZoneReloadAlert {
        let label = ReloadLabelStub()
        label.text = String(format: TimeZoneManager.LocalConstant.reloadCountdownFormat, initialCountdown)
        lastLabel = label
        
        let controller = UIViewController()
        let alert = TimeZoneReloadAlert(viewController: controller, messageLabel: label)
        createdAlerts.append(alert)
        return alert
    }
}

final class TimeZoneManagerTests: XCTestCase {
    
    private func makeManager(
        notificationCenter: NotificationCenterStub = NotificationCenterStub(),
        deviceSyncService: DeviceTimeZoneSyncServiceStub = DeviceTimeZoneSyncServiceStub(),
        presentationManager: PresentationManagerStub = PresentationManagerStub(),
        timerScheduler: TimerSchedulerStub = TimerSchedulerStub(),
        alertFactory: ReloadAlertFactoryStub = ReloadAlertFactoryStub()
    ) -> (
        manager: TimeZoneManager,
        notificationCenter: NotificationCenterStub,
        deviceSyncService: DeviceTimeZoneSyncServiceStub,
        presentationManager: PresentationManagerStub,
        timerScheduler: TimerSchedulerStub,
        alertFactory: ReloadAlertFactoryStub
    ) {
        let manager = TimeZoneManager(
            notificationCenter: notificationCenter,
            deviceTimeZoneSyncService: deviceSyncService,
            presentationManager: presentationManager,
            timerScheduler: timerScheduler,
            reloadAlertFactory: alertFactory
        )
        deviceSyncService.reset()
        return (manager, notificationCenter, deviceSyncService, presentationManager, timerScheduler, alertFactory)
    }
    
    func testSystemTimeZoneChangeSchedulesCountdownAndPostsNotification() {
        let presentationManager = PresentationManagerStub()
        presentationManager.isMainInterfaceLoaded = true
        
        let (manager, notificationCenter, deviceSyncService, _, timerScheduler, alertFactory) = makeManager(
            presentationManager: presentationManager
        )
        
        manager.systemTimeZoneDidChange()
        
        XCTAssertEqual(deviceSyncService.updateCallCount, 1)
        XCTAssertEqual(notificationCenter.postedNames, [.didUpdateUserTimeZone])
        XCTAssertEqual(alertFactory.createdAlerts.count, 1)
        XCTAssertEqual(presentationManager.enqueuedViewControllers.count, 1)
        XCTAssertEqual(timerScheduler.createdTimers.count, 1)
        XCTAssertEqual(timerScheduler.scheduledIntervals, [TimeZoneManager.LocalConstant.reloadCountdownInterval])
        XCTAssertEqual(timerScheduler.addedTimers.count, 1)
        XCTAssertTrue(timerScheduler.addedTimers.elementsEqual(timerScheduler.createdTimers, by: { $0 === $1 }))
        
        guard let timer = timerScheduler.createdTimers.first,
              let label = alertFactory.lastLabel else {
            XCTFail("Timer or label missing")
            return
        }
        
        XCTAssertEqual(label.recordedTexts, [
            String(format: TimeZoneManager.LocalConstant.reloadCountdownFormat, TimeZoneManager.LocalConstant.reloadCountdownStart)
        ])
        
        for expectedCountdown in stride(from: TimeZoneManager.LocalConstant.reloadCountdownStart - 1, through: 1, by: -1) {
            timer.fire()
            XCTAssertEqual(
                label.recordedTexts.last ?? "",
                String(format: TimeZoneManager.LocalConstant.reloadCountdownFormat, expectedCountdown)
            )
        }
        
        timer.fire()
        XCTAssertEqual(timer.invalidateCallCount, 1)
        XCTAssertEqual(presentationManager.dismissCallCount, 1)
        let expectedCountdowns = stride(
            from: TimeZoneManager.LocalConstant.reloadCountdownStart,
            through: 1,
            by: -1
        ).map { countdown -> String in
            String(format: TimeZoneManager.LocalConstant.reloadCountdownFormat, countdown)
        }
        XCTAssertEqual(label.recordedTexts, expectedCountdowns)
    }
    
    func testSystemTimeZoneChangeSkipsCountdownWhenInterfaceNotLoaded() {
        let (manager, notificationCenter, deviceSyncService, presentationManager, timerScheduler, alertFactory) = makeManager()
        
        manager.systemTimeZoneDidChange()
        
        XCTAssertEqual(deviceSyncService.updateCallCount, 1)
        XCTAssertEqual(notificationCenter.postedNames, [.didUpdateUserTimeZone])
        XCTAssertTrue(alertFactory.createdAlerts.isEmpty)
        XCTAssertTrue(presentationManager.enqueuedViewControllers.isEmpty)
        XCTAssertTrue(timerScheduler.createdTimers.isEmpty)
        XCTAssertTrue(timerScheduler.addedTimers.isEmpty)
    }
    
    func testSystemTimeZoneChangeDoesNotDuplicateActiveCountdown() {
        let presentationManager = PresentationManagerStub()
        presentationManager.isMainInterfaceLoaded = true
        
        let (manager, notificationCenter, deviceSyncService, _, timerScheduler, alertFactory) = makeManager(
            presentationManager: presentationManager
        )
        
        manager.systemTimeZoneDidChange()
        manager.systemTimeZoneDidChange()
        
        XCTAssertEqual(deviceSyncService.updateCallCount, 2)
        XCTAssertEqual(notificationCenter.postedNames, [.didUpdateUserTimeZone, .didUpdateUserTimeZone])
        XCTAssertEqual(alertFactory.createdAlerts.count, 1)
        XCTAssertEqual(timerScheduler.createdTimers.count, 1)
        XCTAssertEqual(timerScheduler.addedTimers.count, 1)
        XCTAssertTrue(timerScheduler.addedTimers.elementsEqual(timerScheduler.createdTimers, by: { $0 === $1 }))
    }
    
    func testSystemTimeZoneChangeSchedulesNewCountdownAfterCompletion() {
        let presentationManager = PresentationManagerStub()
        presentationManager.isMainInterfaceLoaded = true
        
        let (manager, _, deviceSyncService, _, timerScheduler, alertFactory) = makeManager(
            presentationManager: presentationManager
        )
        
        manager.systemTimeZoneDidChange()
        guard let firstTimer = timerScheduler.createdTimers.first else {
            XCTFail("First timer missing")
            return
        }
        
        for _ in 0 ..< TimeZoneManager.LocalConstant.reloadCountdownStart {
            firstTimer.fire()
        }
        
        manager.systemTimeZoneDidChange()

        XCTAssertEqual(alertFactory.createdAlerts.count, 2)
        XCTAssertEqual(timerScheduler.createdTimers.count, 2)
        XCTAssertEqual(timerScheduler.addedTimers.count, 2)
        XCTAssertEqual(deviceSyncService.updateCallCount, 2)
    }
    
    func testUpdateDeviceTimeZoneOnServerDelegatesToService() {
        let (manager, _, deviceSyncService, _, _, _) = makeManager()
        
        manager.updateDeviceTimeZoneOnServer()
        
        XCTAssertEqual(deviceSyncService.updateCallCount, 1)
    }
}
