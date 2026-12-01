//
//  PlaybackTimeTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import Foundation
@testable import Squishy
import Testing

@MainActor
struct PlaybackTimeTests
{
    @Test func TimesAreMinutesAndSeconds()
    {
        #expect(PlaybackTime.Text(0) == "0:00")
        #expect(PlaybackTime.Text(5.9) == "0:05", "rounded down")
        #expect(PlaybackTime.Text(65) == "1:05")
        #expect(PlaybackTime.Text(79.3) == "1:19")
        #expect(PlaybackTime.Text(-3) == "0:00")
        #expect(PlaybackTime.Text(.nan) == "0:00")
    }

    @Test func AnHourOrMoreShowsHours()
    {
        #expect(PlaybackTime.Text(3_723) == "1:02:03")
        #expect(PlaybackTime.Text(65, WithHours: true) == "0:01:05")
    }

    @Test func ElapsedAndLengthLineUp()
    {
        #expect(PlaybackTime.Text(Elapsed: 12, Of: 79) == "0:12 / 1:19")
        #expect(PlaybackTime.Text(Elapsed: 12, Of: 3_723) == "0:00:12 / 1:02:03")
    }

    @Test func FramesBecomeSeconds()
    {
        #expect(AudioPlayback.Seconds(Frames: 88_200, Rate: 44_100) == 2)
        #expect(AudioPlayback.Seconds(Frames: 100, Rate: 0) == 0)
    }

    @Test func ADroppedFileHasItsLength() throws
    {
        // ShortTone.oga is half a second long.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Length == 0)
        #expect(Playback.Load([File]))
        #expect(abs(Playback.Length - 0.5) < 0.01)
        #expect(Playback.Elapsed() == 0)
        Playback.Seek(To: 0.5)
        #expect(abs(Playback.Elapsed() - 0.25) < 0.01)
    }
}
