//
//  LoudnessColor.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// The colors that stand for loudness in the frequency views: from blue (quiet) through green and yellow to red (loud).
nonisolated enum LoudnessColor
{
    /// The hue for a loudness from 0 (quiet) to 1 (loud).
    static func Hue(_ Loudness: Double) -> Double
    {
        0.68 * (1 - min(max(Loudness, 0), 1))
    }

    /// - Parameter Loudness: From 0 (quiet) to 1 (loud).
    /// - Parameter Brightness: How brightly it is lit, up to 1.
    static func For(_ Loudness: Double, Brightness: Double = 0.95) -> Color
    {
        Color(hue: Hue(Loudness), saturation: 0.85, brightness: Brightness)
    }
}
