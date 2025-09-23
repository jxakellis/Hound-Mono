//
//  AppVersionTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/16/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

private enum TestConstant {
    static let overriddenOldestCompatibleVersion = "5.0.0"
}

final class AppVersionTests: XCTestCase {
    private var originalOldestCompatibleAppVersionWithAPI: String?

    override func setUp() {
        super.setUp()
        originalOldestCompatibleAppVersionWithAPI = LocalConfiguration.oldestCompatibleAppVersionWithAPI
        LocalConfiguration.oldestCompatibleAppVersionWithAPI = nil
    }

    override func tearDown() {
        LocalConfiguration.oldestCompatibleAppVersionWithAPI = originalOldestCompatibleAppVersionWithAPI
        originalOldestCompatibleAppVersionWithAPI = nil
        super.tearDown()
    }

    func testInitWithKnownVersionStringsReturnsExpectedCases() {
        let mappings: [(version: String, expected: AppVersion)] = [
            ("4.0.0", .v4_0_0),
            ("4.0.1", .v4_0_1),
            ("4.1.0", .v4_1_0),
            ("4.2.0", .v4_2_0),
            ("4.2.1", .v4_2_1),
            ("4.3.0", .v4_3_0),
            (" 4.3.0 ", .v4_3_0),
        ]

        for mapping in mappings {
            XCTAssertEqual(AppVersion(from: mapping.version), mapping.expected)
        }
    }

    func testInitWithUnknownVersionStringsStoresOtherCase() {
        let unknownVersions: [(input: String, expectedStored: String)] = [
            ("5.0.0", "5.0.0"),
            (" 5.0.0 ", "5.0.0"),
            ("2024.1", "2024.1"),
            ("beta", "beta"),
            ("4.0.0-beta", "4.0.0-beta"),
        ]

        for version in unknownVersions {
            let resolved = AppVersion(from: version.input)
            guard case let .other(value) = resolved else {
                XCTFail("Expected other case for version \(version.input)")
                continue
            }
            XCTAssertEqual(value, version.expectedStored)
        }
    }

    func testRawValueRoundTripsForKnownVersions() {
        for version in AppVersion.allCases {
            XCTAssertEqual(AppVersion(from: version.rawValue), version)
        }
    }

    func testAllCasesAreOrderedAscending() {
        let expectedOrder: [AppVersion] = [.v4_0_0, .v4_0_1, .v4_1_0, .v4_2_0, .v4_2_1, .v4_3_0]
        XCTAssertEqual(AppVersion.allCases, expectedOrder)
        XCTAssertEqual(AppVersion.allCases.sorted(), expectedOrder)
        XCTAssertEqual(AppVersion.allCases.max(), expectedOrder.last)
    }

    func testOldestCompatibleAPIVersionDefaultsToBundledValueWhenUnconfigured() {
        XCTAssertEqual(AppVersion.oldestCompatibleAppVersionWithAPI, .v4_2_1)
    }

    func testComparableOrdersSemanticVersionsCorrectly() {
        XCTAssertLessThan(AppVersion.v4_0_0, .v4_0_1)
        XCTAssertLessThan(AppVersion.v4_0_1, .v4_1_0)
        XCTAssertLessThan(AppVersion.v4_2_1, .v4_3_0)
        XCTAssertGreaterThan(AppVersion.v4_3_0, .v4_2_0)
    }

    func testComparableHandlesOtherVersionsWithNumericIdentifiers() {
        let futureVersion = AppVersion(from: "5.0.0")
        XCTAssertGreaterThan(futureVersion, AppVersion.v4_3_0)
        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: futureVersion))
    }

    func testComparableHandlesOtherVersionsWithNonNumericIdentifiers() {
        let unknown = AppVersion(from: "beta")
        XCTAssertLessThan(unknown, AppVersion.v4_0_0)
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: unknown))
    }

    func testComparableOrdersTextualOtherValuesDeterministically() {
        let alpha = AppVersion(from: "alpha")
        let beta = AppVersion(from: "beta")
        let uppercaseBeta = AppVersion(from: "BETA")

        XCTAssertLessThan(alpha, beta)
        XCTAssertLessThan(uppercaseBeta, beta)
        XCTAssertGreaterThan(beta, alpha)
    }

    func testComparableHandlesPreReleaseSuffixes() {
        let alpha = AppVersion(from: "4.0.0-alpha")
        let beta = AppVersion(from: "4.0.0-beta")
        let releaseCandidate = AppVersion(from: "4.0.0-rc1")
        let underscoreReleaseCandidate = AppVersion(from: "4.0.0_rc1")

        XCTAssertLessThan(alpha, beta)
        XCTAssertLessThan(beta, releaseCandidate)
        XCTAssertLessThan(releaseCandidate, underscoreReleaseCandidate)
        XCTAssertLessThan(releaseCandidate, .v4_0_0)
        XCTAssertLessThan(underscoreReleaseCandidate, .v4_0_0)
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: alpha))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: releaseCandidate))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: underscoreReleaseCandidate))
    }

    func testComparableHandlesDifferentComponentCounts() {
        let shorter = AppVersion(from: "4.3")
        let equal = AppVersion(from: "4.3.0")
        let longer = AppVersion(from: "4.3.0.1")

        XCTAssertLessThan(shorter, .v4_3_0)
        XCTAssertEqual(equal, .v4_3_0)
        XCTAssertGreaterThan(longer, .v4_3_0)
    }

    func testAPICompatibilityRequiresOldestCompatibleVersionOrNewer() {
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: nil))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: .v4_0_0))
        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: .v4_2_1))
        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: .v4_3_0))
    }

    func testAPICompatibilityUsesLocalConfigurationOverride() {
        LocalConfiguration.oldestCompatibleAppVersionWithAPI = TestConstant.overriddenOldestCompatibleVersion
        let overridden = AppVersion.oldestCompatibleAppVersionWithAPI

        XCTAssertEqual(overridden, AppVersion(from: TestConstant.overriddenOldestCompatibleVersion))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: .v4_3_0))
        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: AppVersion(from: TestConstant.overriddenOldestCompatibleVersion)))
    }

    func testDataCompatibilityRequiresOldestDataVersionOrNewer() {
        XCTAssertFalse(AppVersion.isCompatible(for: .data, with: nil))
        XCTAssertFalse(AppVersion.isCompatible(for: .data, with: .v4_2_1))
        XCTAssertTrue(AppVersion.isCompatible(for: .data, with: .v4_3_0))
    }

    func testReleaseNotesForOtherVersionIsEmpty() {
        let releaseNotes = AppVersion.other("5.0.0").releaseNotes.string
        XCTAssertTrue(releaseNotes.isEmpty)
    }

    func testReleaseNotesArePresentForKnownVersions() {
        for version in AppVersion.allCases {
            let notes = version.releaseNotes.string.trimmingCharacters(in: .whitespacesAndNewlines)
            XCTAssertFalse(notes.isEmpty, "Expected release notes for \(version.rawValue)")
        }
    }
}
