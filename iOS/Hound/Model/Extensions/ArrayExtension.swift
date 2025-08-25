//
//  ArrayExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/18/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension Array {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

extension Array where Element: CustomStringConvertible {
    func joined(separator: String, endingSeparator: String) -> String {
        switch count {
        case 0: return ""
        case 1: return self[0].description
        case 2: return map { $0.description }.joined(separator: endingSeparator)
        default:
            let allButLast = dropLast().map { $0.description }.joined(separator: separator)
            return "\(allButLast)\(endingSeparator)\(last!.description)" // swiftlint:disable:this force_unwrapping
        }
    }
}

extension Array where Element: Comparable {
    /// Returns true if both arrays contain the same elements irrespective of order.
    /// Elements must conform to Comparable to provide a deterministic sort for comparison.
    func isEqualIgnoringOrder(to other: [Element]) -> Bool {
        guard count == other.count else { return false }
        return self.sorted() == other.sorted()
    }
}
