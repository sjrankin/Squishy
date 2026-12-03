//
//  DefaultSizeStoreTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Foundation
@testable import Squishy
import Testing

struct DefaultSizeStoreTests
{
    private let Starting = CGSize(width: 512, height: 256)
    private let Minimum = CGSize(width: 256, height: 128)

    /// Runs a check with settings of its own, so the app's saved size is never touched.
    private func WithStore(_ Check: (DefaultSizeStore) throws -> Void) throws
    {
        let Name = "DefaultSizeStoreTests.\(UUID().uuidString)"
        let Defaults = try #require(UserDefaults(suiteName: Name))
        defer
        {
            Defaults.removePersistentDomain(forName: Name)
        }
        try Check(DefaultSizeStore(Defaults: Defaults, Starting: Starting, Minimum: Minimum))
    }

    @Test func WithNothingSavedTheStartingSizeIsUsed() throws
    {
        try WithStore
        {
            Store in
            #expect(Store.Load() == Starting)
        }
    }

    @Test func ASavedSizeIsRememberedByANewStore() throws
    {
        try WithStore
        {
            Store in
            Store.Save(CGSize(width: 700, height: 361))
            let Later = DefaultSizeStore(Defaults: Store.Defaults, Starting: Starting, Minimum: Minimum)
            #expect(Later.Load() == CGSize(width: 700, height: 361))
        }
    }

    @Test func ASizeTooSmallIsIgnored() throws
    {
        try WithStore
        {
            Store in
            Store.Save(CGSize(width: 700, height: 20))
            #expect(Store.Load() == Starting)
        }
    }
}
