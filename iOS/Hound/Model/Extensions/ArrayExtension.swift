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

extension Array {
    /// Inserts `newElement` into the array, preserving the order defined by
    /// `areInIncreasingOrder` using a binary search for the insertion index.
    mutating func insertSorted(_ newElement: Element, using areInIncreasingOrder: (Element, Element) -> Bool) {
        var low = startIndex
        var high = endIndex

        while low < high {
            let mid = index(low, offsetBy: distance(from: low, to: high) / 2)
            if areInIncreasingOrder(self[mid], newElement) {
                low = index(after: mid)
            }
            else {
                high = mid
            }
        }

        insert(newElement, at: low)
    }

    func chunked(into chunkSize: Int) -> [[Element]] {
        guard chunkSize > 0 else { return isEmpty ? [] : [self] }
        guard !isEmpty else { return [] }

        var chunks: [[Element]] = []
        chunks.reserveCapacity((count + chunkSize - 1) / chunkSize)

        var lowerBound = startIndex
        while lowerBound < endIndex {
            let upperBound = index(lowerBound, offsetBy: chunkSize, limitedBy: endIndex) ?? endIndex
            chunks.append(Array(self[lowerBound ..< upperBound]))
            lowerBound = upperBound
        }

        return chunks
    }
}
