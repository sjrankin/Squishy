//
//  SampleSizeTextTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

@testable import Squishy
import Testing

@MainActor
struct SampleSizeTextTests
{
    /// A player with a file loaded and its waveform read.
    private func MakePlayback() async throws -> AudioPlayback
    {
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        for _ in 0 ..< 200 where Playback.Samples == nil
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        return Playback
    }

    @Test func ResettingTheRollingMeanEmptiesTheBox() async throws
    {
        let Playback = try await MakePlayback()
        Playback.SampleSizeText = "20"
        Playback.ApplyRolling(Window: 20)
        #expect(Playback.SampleSizeText == "20")
        Playback.ResetRolling()
        #expect(Playback.SampleSizeText.isEmpty)
    }

    @Test func ClearingTheFileEmptiesTheBox() async throws
    {
        let Playback = try await MakePlayback()
        Playback.SampleSizeText = "20"
        Playback.ApplyRolling(Window: 20)
        Playback.Clear()
        #expect(Playback.SampleSizeText.isEmpty)
    }
}
