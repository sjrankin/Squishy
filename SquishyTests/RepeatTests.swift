//
//  RepeatTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Foundation
@testable import Squishy
import Testing

@MainActor
struct RepeatTests
{
    @Test func RepeatStartsOffAndStaysAsSetAfterClear() throws
    {
        let Playback = AudioPlayback()
        #expect(!Playback.Repeats)
        Playback.Repeats = true
        Playback.Clear()
        #expect(Playback.Repeats)
    }

    @Test func WithRepeatOnPlayingCarriesOnPastTheEnd() async throws
    {
        // Half a second of sound.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.Repeats = true
        Playback.Play()
        try await Task.sleep(for: .milliseconds(1_800))
        #expect(Playback.IsPlaying, "\(Playback.Problem ?? "")")
        // Turned off, it stops at the end of the time through it is on.
        Playback.Repeats = false
        for _ in 0 ..< 500 where Playback.IsPlaying
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!Playback.IsPlaying)
        #expect(Playback.Problem == nil)
    }
}
