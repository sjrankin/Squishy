//
//  PlaybackTime.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import Foundation

/// Times shown to the user, such as how far playback has got and how long the file is.
nonisolated enum PlaybackTime
{
    /// A time as minutes and seconds, such as `1:05`, or as hours, minutes and seconds, such as `1:02:03`. Seconds are rounded
    /// down, so the time shown only moves on once a whole second has passed.
    /// - Parameter Seconds: The time.
    /// - Parameter WithHours: True to show hours even under an hour (`0:01:05`), so it lines up with a time of an hour or more.
    ///   Times of an hour or more always show hours.
    static func Text(_ Seconds: Double, WithHours: Bool = false) -> String
    {
        let Whole = Swift.Duration.seconds(Int(max(Seconds.isFinite ? Seconds : 0, 0)))
        let ShowsHours = WithHours || Whole >= .seconds(3_600)
        return Whole.formatted(.time(pattern: ShowsHours ? .hourMinuteSecond : .minuteSecond))
    }

    /// Elapsed time and total length together, such as `0:12 / 1:19`, or `0:00:12 / 1:02:03` for a file an hour or more long.
    static func Text(Elapsed: Double, Of Length: Double) -> String
    {
        let WithHours = Length >= 3_600
        return "\(Text(Elapsed, WithHours: WithHours)) / \(Text(Length, WithHours: WithHours))"
    }
}
