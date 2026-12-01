//
//  PlayheadTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation
import CoreGraphics
@testable import Squishy
import SwiftUI
import Testing

@MainActor
struct PlayheadTests
{
    private let Space = CGRect(x: 0, y: 0, width: 600, height: 100)

    @Test func ThePlayheadGoesFromEndToEndOfTheWaveform()
    {
        // Inset by 1, as the waveform's line is: the start is at x 1, the end at x 599, the middle at x 300.
        #expect(PlayheadShape.X(Progress: 0, In: Space, Inset: 1) == 1)
        #expect(PlayheadShape.X(Progress: 1, In: Space, Inset: 1) == 599)
        #expect(PlayheadShape.X(Progress: 0.5, In: Space, Inset: 1) == 300)
        #expect(PlayheadShape.X(Progress: 2, In: Space, Inset: 1) == 599)
        #expect(PlayheadShape.X(Progress: -1, In: Space, Inset: 1) == 1)
    }

    @Test func ThePlayheadIsAFullHeightLine()
    {
        let Bounds = PlayheadShape(Progress: 0.25, Inset: 0).path(in: Space).boundingRect
        #expect(Bounds.minX == 150 && Bounds.maxX == 150)
        #expect(Bounds.minY == 0 && Bounds.maxY == 100)
    }

    @Test func AClickGivesThePlaceUnderIt()
    {
        #expect(PlayheadShape.Progress(AtX: 1, In: Space, Inset: 1) == 0)
        #expect(PlayheadShape.Progress(AtX: 300, In: Space, Inset: 1) == 0.5)
        #expect(PlayheadShape.Progress(AtX: 599, In: Space, Inset: 1) == 1)
        #expect(PlayheadShape.Progress(AtX: 0, In: Space, Inset: 1) == 0)
        #expect(PlayheadShape.Progress(AtX: 600, In: Space, Inset: 1) == 1)
        // And back again.
        let X = PlayheadShape.X(Progress: 0.3, In: Space, Inset: 1)
        #expect(abs(PlayheadShape.Progress(AtX: X, In: Space, Inset: 1) - 0.3) < 1e-9)
    }

    @Test func FramesForAPlace()
    {
        #expect(AudioPlayback.Frame(At: 0, Of: 1_000) == 0)
        #expect(AudioPlayback.Frame(At: 0.25, Of: 1_000) == 250)
        #expect(AudioPlayback.Frame(At: 1, Of: 1_000) == 1_000)
        #expect(AudioPlayback.Frame(At: 5, Of: 1_000) == 1_000)
    }

    @Test func SeekingWhilePausedMovesThePlayhead() throws
    {
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        Playback.Seek(To: 0.5)
        #expect(Playback.Progress() == 0, "nothing to seek in with no file")
        #expect(Playback.Load([File]))
        Playback.Seek(To: 0.6)
        #expect(Playback.Progress() == 0.6)
        #expect(!Playback.IsPlaying)
    }

    @Test func PlayStartsFromWhereThePlayheadWasMoved() async throws
    {
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.Seek(To: 0.5)
        Playback.Play()
        try #require(Playback.IsPlaying, "\(Playback.Problem ?? "")")
        #expect(Playback.Progress() >= 0.5)
        // Seeking while playing keeps playing, from the new place.
        Playback.Seek(To: 0.1)
        #expect(Playback.IsPlaying)
        let After = Playback.Progress()
        #expect(After >= 0.1 && After < 0.5)
        Playback.Pause()
    }

    @Test func ProgressFollowsTheClockWhilePlaying()
    {
        // A 10-second file, started a quarter of the way in, after 2.5 seconds is halfway; it stops at the end.
        #expect(AudioPlayback.Progress(From: 0.25, After: .milliseconds(2_500), Length: 10) == 0.5)
        #expect(AudioPlayback.Progress(From: 0.25, After: .seconds(60), Length: 10) == 1)
        #expect(AudioPlayback.Progress(From: 0.25, After: .seconds(1), Length: 0) == 0.25)
    }

    @Test func TheEngineStartsTheSoundAndReportsItsEnd() async throws
    {
        // The engine runs away from the main thread; its reports come back as events. The half-second tone starts, the playhead
        // moves, and at the end Play becomes available again with the playhead back at the start.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.Play()
        try await Task.sleep(for: .milliseconds(200))
        #expect(Playback.Problem == nil)
        #expect(Playback.Progress() > 0, "the playhead moves once the sound has started")
        for _ in 0 ..< 100 where Playback.IsPlaying
        {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(!Playback.IsPlaying, "the end is reported")
        #expect(Playback.Progress() == 0)
    }

    @Test func PlayingFromTheMiddleEndsSooner() async throws
    {
        // From three quarters of the way into the half-second tone, the rest takes about an eighth of a second.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.Seek(To: 0.75)
        let Clock = ContinuousClock()
        let Started = Clock.now
        Playback.Play()
        for _ in 0 ..< 100 where Playback.IsPlaying
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!Playback.IsPlaying)
        #expect(Playback.Problem == nil)
        let Took = Started.duration(to: Clock.now)
        #expect(Took > .milliseconds(80) && Took < .milliseconds(400))
    }

    @Test func ProgressIsTheShareOfFramesPlayed()
    {
        #expect(AudioPlayback.Fraction(Played: 0, Of: 1_000) == 0)
        #expect(AudioPlayback.Fraction(Played: 250, Of: 1_000) == 0.25)
        #expect(AudioPlayback.Fraction(Played: 2_000, Of: 1_000) == 1)
        #expect(AudioPlayback.Fraction(Played: -5, Of: 1_000) == 0)
        #expect(AudioPlayback.Fraction(Played: 10, Of: 0) == 0)
    }

    @Test func ProgressStartsAtZeroAndHoldsWhenPaused() async throws
    {
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Progress() == 0)
        #expect(Playback.Load([File]))
        #expect(Playback.Progress() == 0)
        Playback.Play()
        try #require(Playback.IsPlaying, "\(Playback.Problem ?? "")")
        try await Task.sleep(for: .milliseconds(150))
        Playback.Pause()
        let Held = Playback.Progress()
        // The half-second tone has been playing for part of a second; the engine may take a moment to start.
        #expect(Held >= 0 && Held < 1)
        #expect(Playback.HeldProgress == Held)
        try await Task.sleep(for: .milliseconds(50))
        #expect(Playback.Progress() == Held, "it stays put while paused")
    }
}
