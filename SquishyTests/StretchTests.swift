//
//  StretchTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import Foundation
@testable import Squishy
import Testing

/// The window's horizontal scale stretching the music in time.
@MainActor
struct StretchTests
{
    @Test func WiderIsSlowerAndNarrowerIsFaster()
    {
        #expect(AudioPlayback.Rate(ForStretch: 1) == 1)
        #expect(AudioPlayback.Rate(ForStretch: 2) == 0.5)
        #expect(AudioPlayback.Rate(ForStretch: 0.5) == 2)
    }

    @Test func TheRateStaysWithinWhatTheStretcherCanDo()
    {
        #expect(AudioPlayback.Rate(ForStretch: 100) == 1.0 / 32)
        #expect(AudioPlayback.Rate(ForStretch: 0.001) == 32)
        #expect(AudioPlayback.Rate(ForStretch: 0) == 1)
        #expect(AudioPlayback.Rate(ForStretch: -1) == 1)
        #expect(AudioPlayback.Rate(ForStretch: .infinity) == 1)
    }

    @Test func ThePlayheadMovesAtTheStretchedSpeed()
    {
        // A 10-second file at half speed has got a quarter of the way in after 5 seconds, not halfway.
        #expect(AudioPlayback.Progress(From: 0, After: .seconds(5), Length: 10, Rate: 0.5) == 0.25)
        #expect(AudioPlayback.Progress(From: 0, After: .seconds(2), Length: 10, Rate: 2) == 0.4)
    }

    @Test func SetStretchSetsTheRate()
    {
        let Playback = AudioPlayback()
        Playback.SetStretch(2)
        #expect(Playback.Rate == 0.5)
        Playback.SetStretch(1)
        #expect(Playback.Rate == 1)
    }

    @Test func TheLengthShownIsThePlayingTime()
    {
        // A 79-second file in a window twice as wide takes 2:38; in one half as wide, 0:39.5.
        #expect(AudioPlayback.PlayingLength(79, Rate: AudioPlayback.Rate(ForStretch: 2)) == 158)
        #expect(AudioPlayback.PlayingLength(79, Rate: AudioPlayback.Rate(ForStretch: 0.5)) == 39.5)
        #expect(AudioPlayback.PlayingLength(79, Rate: 0) == 79)
        #expect(PlaybackTime.Text(Elapsed: 0, Of: AudioPlayback.PlayingLength(79, Rate: 0.5)) == "0:00 / 2:38")
    }

    @Test func ElapsedAndLengthFollowTheStretch() throws
    {
        // The half-second tone, moved halfway, in a window twice as wide: a second long, half a second in.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.Seek(To: 0.5)
        Playback.SetStretch(2)
        #expect(abs(Playback.PlayingLength - 1) < 0.01)
        #expect(abs(Playback.Elapsed() - 0.5) < 0.01)
        Playback.SetStretch(1)
        #expect(abs(Playback.PlayingLength - 0.5) < 0.01)
        #expect(abs(Playback.Elapsed() - 0.25) < 0.01)
    }

    @Test func AStretchedSoundTakesLongerToPlay() async throws
    {
        // The half-second tone at half speed (the window twice as wide) takes about a second; at double speed, about a quarter.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Slow = try await TimeToPlay(File, Stretch: 2)
        let Fast = try await TimeToPlay(File, Stretch: 0.5)
        #expect(Slow > .milliseconds(800) && Slow < .milliseconds(1_500), "\(Slow)")
        #expect(Fast > .milliseconds(150) && Fast < .milliseconds(450), "\(Fast)")
    }

    /// How long a file takes to play to the end at a stretch.
    private func TimeToPlay(_ File: URL, Stretch: Double) async throws -> Duration
    {
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.SetStretch(Stretch)
        let Clock = ContinuousClock()
        let Started = Clock.now
        Playback.Play()
        for _ in 0 ..< 300 where Playback.IsPlaying
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!Playback.IsPlaying)
        #expect(Playback.Problem == nil)
        return Started.duration(to: Clock.now)
    }
}
