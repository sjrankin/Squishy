//
//  TestBundle.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import Foundation

/// Finds files that come with the tests, such as `ShortTone.oga`.
final class TestBundle
{
    /// A file in the test bundle.
    /// - Parameter Name: The file's name, with its extension.
    /// - Returns: Its location, or `nil` if it is not in the bundle.
    static func File(_ Name: String) -> URL?
    {
        let Parts = Name.split(separator: ".", maxSplits: 1)
        return Bundle(for: TestBundle.self).url(forResource: String(Parts.first ?? ""),
                                                 withExtension: Parts.count > 1 ? String(Parts[1]) : nil)
    }
}
