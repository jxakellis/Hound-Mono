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
    static let futureVersionRawValue = "999.0.0"
    static let definitelyOutdatedVersionRawValue = "0.0.1"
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
        for version in AppVersion.allCases {
            let padded = "  \(version.rawValue)  "
            XCTAssertEqual(AppVersion(from: padded), version)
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

    func testComparableOrdersSemanticVersionsCorrectly() {
        let base = AppVersion(from: "10.0.0")
        let patch = AppVersion(from: "10.0.1")
        let minor = AppVersion(from: "10.1.0")
        let major = AppVersion(from: "11.0.0")

        XCTAssertLessThan(base, patch)
        XCTAssertLessThan(patch, minor)
        XCTAssertLessThan(minor, major)
        XCTAssertGreaterThan(major, base)
    }

    func testComparableHandlesOtherVersionsWithNumericIdentifiers() {
        let futureVersion = AppVersion(from: TestConstant.futureVersionRawValue)
        XCTAssertGreaterThan(futureVersion, AppVersion.oldestCompatibleDataVersion)
        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: futureVersion))
    }

    func testComparableHandlesOtherVersionsWithNonNumericIdentifiers() {
        let unknown = AppVersion(from: "beta")
        XCTAssertLessThan(unknown, AppVersion.oldestCompatibleDataVersion)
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
        guard let baseline = AppVersion.oldestCompatibleAppVersionWithAPI else {
            XCTFail("Expected bundled baseline to be available")
            return
        }

        let alpha = AppVersion(from: "\(baseline.rawValue)-alpha")
        let beta = AppVersion(from: "\(baseline.rawValue)-beta")
        let releaseCandidate = AppVersion(from: "\(baseline.rawValue)-rc1")
        let underscoreReleaseCandidate = AppVersion(from: "\(baseline.rawValue)_rc1")

        XCTAssertLessThan(alpha, beta)
        XCTAssertLessThan(beta, releaseCandidate)
        XCTAssertLessThan(releaseCandidate, underscoreReleaseCandidate)
        XCTAssertLessThan(releaseCandidate, baseline)
        XCTAssertLessThan(underscoreReleaseCandidate, baseline)
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: alpha))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: releaseCandidate))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: underscoreReleaseCandidate))
    }

    func testComparableHandlesDifferentComponentCounts() {
        let shorter = AppVersion(from: "42.7")
        let equal = AppVersion(from: "42.7.0")
        let longer = AppVersion(from: "42.7.0.1")

        XCTAssertLessThan(shorter, equal)
        XCTAssertEqual(equal, AppVersion(from: equal.rawValue))
        XCTAssertGreaterThan(longer, equal)
    }

    func testAPICompatibilityUsesLocalConfigurationOverride() {
        LocalConfiguration.oldestCompatibleAppVersionWithAPI = TestConstant.overriddenOldestCompatibleVersion
        let overridden = AppVersion.oldestCompatibleAppVersionWithAPI

        let expectedOverride = AppVersion(from: TestConstant.overriddenOldestCompatibleVersion)
        XCTAssertEqual(overridden, expectedOverride)
        let clearlyOutdated = AppVersion(from: TestConstant.definitelyOutdatedVersionRawValue)
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: clearlyOutdated))
        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: expectedOverride))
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

    func testAllCasesAreSortedAndExcludeOtherCase() {
        let versions = AppVersion.allCases
        XCTAssertEqual(versions, versions.sorted())
        XCTAssertTrue(versions.allSatisfy { version in
            if case .other = version { return false }
            return true
        })
    }

    func testCompatibilityRejectsNilVersions() {
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: nil))
        XCTAssertFalse(AppVersion.isCompatible(for: .data, with: nil))
    }

    func testDefaultAPICompatibilityBaseline() {
        guard let baseline = AppVersion.oldestCompatibleAppVersionWithAPI else {
            XCTFail("Expected bundled baseline to be available")
            return
        }

        let preRelease = AppVersion(from: "\(baseline.rawValue)-alpha")

        XCTAssertTrue(AppVersion.isCompatible(for: .api, with: baseline))
        XCTAssertFalse(AppVersion.isCompatible(for: .api, with: preRelease))
    }

    func testDataCompatibilityBaseline() {
        let baseline = AppVersion.oldestCompatibleDataVersion
        let preRelease = AppVersion(from: "\(baseline.rawValue)-alpha")
        let future = AppVersion(from: TestConstant.futureVersionRawValue)

        XCTAssertTrue(AppVersion.isCompatible(for: .data, with: baseline))
        XCTAssertFalse(AppVersion.isCompatible(for: .data, with: preRelease))
        XCTAssertTrue(AppVersion.isCompatible(for: .data, with: future))
    }
}
