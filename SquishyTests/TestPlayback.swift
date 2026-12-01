//
//  TestPlayback.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import Foundation
@testable import Squishy
import Testing

/// Plays sound for real and times it, for tests of speed and pitch.
///
/// Tests run side by side, and real playback can be held up by the others, so a single timing can come out late. The tests compare
/// two timings made the same way (one with the setting, one without) rather than one timing against fixed limits.
@MainActor
enum TestPlayback
{
    /// How long a file takes to play to its end.
    /// - Parameter From: Where to start, 0 to 1.
    /// - Parameter Stretch: The window's horizontal scale.
    /// - Parameter Pitch: The window's vertical scale.
    static func TimeToPlay(_ File: URL, From Start: Double = 0, Stretch: Double = 1, Pitch: Double = 1) async throws -> Duration
    {
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.SetStretch(Stretch)
        Playback.SetPitch(Pitch)
        Playback.Seek(To: Start)
        let Clock = ContinuousClock()
        let Started = Clock.now
        Playback.Play()
        for _ in 0 ..< 500 where Playback.IsPlaying
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!Playback.IsPlaying, "it plays to the end")
        #expect(Playback.Problem == nil)
        return Started.duration(to: Clock.now)
    }

    /// How many times longer one time is than another.
    static func Ratio(_ Time: Duration, To Other: Duration) -> Double
    {
        Time / Other
    }
}
