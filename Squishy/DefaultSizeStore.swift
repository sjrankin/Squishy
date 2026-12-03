//
//  DefaultSizeStore.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Foundation

/// Remembers, from one launch to the next, the size of the waveform area the user has made the default.
nonisolated struct DefaultSizeStore
{
    /// Where it is kept.
    var Defaults: UserDefaults = .standard
    /// The size used until another is saved.
    let Starting: CGSize
    /// The smallest size that makes sense: a saved size smaller than this, either way, is ignored.
    let Minimum: CGSize

    static let WidthKey = "DefaultWaveformWidth"
    static let HeightKey = "DefaultWaveformHeight"

    /// The saved size, or `Starting` if none has been saved or what is there is not a usable size.
    func Load() -> CGSize
    {
        // A missing number reads as 0, which is too small to be used.
        let Saved = CGSize(width: Defaults.double(forKey: Self.WidthKey), height: Defaults.double(forKey: Self.HeightKey))
        guard Saved.width.isFinite, Saved.height.isFinite, Saved.width >= Minimum.width, Saved.height >= Minimum.height else
        {
            return Starting
        }
        return Saved
    }

    /// Saves a size to be the default from now on.
    func Save(_ Size: CGSize)
    {
        Defaults.set(Double(Size.width), forKey: Self.WidthKey)
        Defaults.set(Double(Size.height), forKey: Self.HeightKey)
    }
}
