//
//  ConnectivityManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class ConnectivityManagerTests: XCTestCase {

    private enum TestConstant {
        static let monitorQueueLabel = "com.hound.tests.connectivity-manager.monitor-queue"
    }

    private var pathMonitor: MockConnectivityPathMonitor!
    private var monitorQueue: DispatchQueue!
    private var connectivityManager: ConnectivityManager!

    override func setUpWithError() throws {
        try super.setUpWithError()
        pathMonitor = MockConnectivityPathMonitor()
        monitorQueue = DispatchQueue(label: TestConstant.monitorQueueLabel)
        let dependencies = ConnectivityManagerDependencies(pathMonitor: pathMonitor, monitorQueue: monitorQueue)
        connectivityManager = ConnectivityManager(dependencies: dependencies)
    }

    override func tearDownWithError() throws {
        connectivityManager = nil
        monitorQueue = nil
        pathMonitor = nil
        try super.tearDownWithError()
    }

    func testInitializationConfiguresMonitor() {
        XCTAssertEqual(pathMonitor.setHandlerCallCount, 1)
        XCTAssertEqual(pathMonitor.startCallCount, 1)
        XCTAssertNotNil(pathMonitor.startedQueue)
        XCTAssertTrue(pathMonitor.startedQueue === monitorQueue)
    }

    func testInitialStatusIsNotDetermined() {
        XCTAssertEqual(connectivityManager.connectivityStatus, .notDetermined)
    }

    func testSatisfiedPathStatusUpdatesConnectivityStatusToConnected() {
        sendStatus(.satisfied)
        XCTAssertEqual(connectivityManager.connectivityStatus, .connected)
    }

    func testUnsatisfiedPathStatusUpdatesConnectivityStatusToNotConnected() {
        sendStatus(.unsatisfied)
        XCTAssertEqual(connectivityManager.connectivityStatus, .notConnected)
    }

    func testRequiresConnectionPathStatusUpdatesConnectivityStatusToNotConnected() {
        sendStatus(.requiresConnection)
        XCTAssertEqual(connectivityManager.connectivityStatus, .notConnected)
    }

    func testUnknownPathStatusUpdatesConnectivityStatusToNotConnected() {
        sendStatus(.unknown)
        XCTAssertEqual(connectivityManager.connectivityStatus, .notConnected)
    }

    func testStatusTransitionsFromNotConnectedToConnected() {
        sendStatus(.unsatisfied)
        XCTAssertEqual(connectivityManager.connectivityStatus, .notConnected)

        sendStatus(.satisfied)
        XCTAssertEqual(connectivityManager.connectivityStatus, .connected)
    }

    func testStatusTransitionsFromConnectedToNotConnected() {
        sendStatus(.satisfied)
        XCTAssertEqual(connectivityManager.connectivityStatus, .connected)

        sendStatus(.unknown)
        XCTAssertEqual(connectivityManager.connectivityStatus, .notConnected)
    }

    func testConnectivityStatusDescription() {
        XCTAssertEqual("\(ConnectivityStatus.notDetermined)", ".notDetermined")
        XCTAssertEqual("\(ConnectivityStatus.connected)", ".connected")
        XCTAssertEqual("\(ConnectivityStatus.notConnected)", ".notConnected")
    }

    // MARK: - Helpers

    private func sendStatus(_ status: ConnectivityPathStatus) {
        pathMonitor.send(status: status)
        monitorQueue.sync {}
    }
}

private final class MockConnectivityPathMonitor: ConnectivityPathMonitoring {

    private var handler: (@Sendable (ConnectivityPathStatus) -> Void)?

    private(set) var setHandlerCallCount = 0
    private(set) var startCallCount = 0
    private(set) var startedQueue: DispatchQueue?

    func setPathUpdateHandler(_ handler: @escaping @Sendable (ConnectivityPathStatus) -> Void) {
        setHandlerCallCount += 1
        self.handler = handler
    }

    func start(queue: DispatchQueue) {
        startCallCount += 1
        startedQueue = queue
    }

    func send(status: ConnectivityPathStatus) {
        guard let handler else { return }
        if let queue = startedQueue {
            queue.async {
                handler(status)
            }
        }
        else {
            handler(status)
        }
    }
}
