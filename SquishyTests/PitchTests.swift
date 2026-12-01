//
//  PitchTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation
import Foundation
@testable import Squishy
import Testing

/// The window's vertical scale raising and lowering the pitch.
@MainActor
struct PitchTests
{
    @Test func TallerIsHigherAndShorterIsLower()
    {
        #expect(AudioPlayback.Cents(ForScale: 1) == 0)
        #expect(AudioPlayback.Cents(ForScale: 2) == 1_200, "twice as tall is an octave up")
        #expect(AudioPlayback.Cents(ForScale: 0.5) == -1_200, "half as tall is an octave down")
        #expect(abs(AudioPlayback.Cents(ForScale: pow(2, 1.0 / 12)) - 100) < 1e-9, "a twelfth of an octave is a semitone")
    }

    @Test func ThePitchStaysWithinWhatTheStretcherCanDo()
    {
        #expect(AudioPlayback.Cents(ForScale: 10) == 2_400)
        #expect(AudioPlayback.Cents(ForScale: 0.1) == -2_400)
        #expect(AudioPlayback.Cents(ForScale: 0) == 0)
        #expect(AudioPlayback.Cents(ForScale: .nan) == 0)
    }

    @Test func SetPitchSetsTheCents()
    {
        let Playback = AudioPlayback()
        Playback.SetPitch(2)
        #expect(Playback.Cents == 1_200)
        Playback.SetPitch(1)
        #expect(Playback.Cents == 0)
    }

    @Test func ThePitchChangesTheFrequencyNotTheSpeed() throws
    {
        // A 440 Hz tone through the same kind of time stretcher the app uses, set for a window twice as tall, comes out at about
        // 880 Hz; for one half as tall, about 220 Hz.
        #expect(abs(try Frequency(Of: 440, Cents: AudioPlayback.Cents(ForScale: 2)) - 880) < 20)
        #expect(abs(try Frequency(Of: 440, Cents: AudioPlayback.Cents(ForScale: 0.5)) - 220) < 20)
        #expect(abs(try Frequency(Of: 440, Cents: 0) - 440) < 20)
    }

    @Test func APitchedSoundTakesAsLongToPlay() async throws
    {
        // The half-second tone an octave up still takes about half a second.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Playback = AudioPlayback()
        #expect(Playback.Load([File]))
        Playback.SetPitch(2)
        let Clock = ContinuousClock()
        let Started = Clock.now
        Playback.Play()
        for _ in 0 ..< 300 where Playback.IsPlaying
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        let Took = Started.duration(to: Clock.now)
        #expect(Playback.Problem == nil)
        #expect(Took > .milliseconds(350) && Took < .milliseconds(800), "\(Took)")
    }

    /// Plays a sine tone through a time stretcher with its pitch set, rendered offline, and measures the frequency that comes out by
    /// counting how often the sound crosses zero going up.
    private func Frequency(Of Tone: Double, Cents: Double) throws -> Double
    {
        let Rate = 44_100.0
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: Rate, channels: 1))
        let Frames: AVAudioFrameCount = 44_100
        let Source = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: Frames))
        Source.frameLength = Frames
        let Samples = try #require(Source.floatChannelData?[0])
        for Frame in 0 ..< Int(Frames)
        {
            Samples[Frame] = Float(0.5 * sin(2 * .pi * Tone * Double(Frame) / Rate))
        }
        let Engine = AVAudioEngine()
        let Player = AVAudioPlayerNode()
        let Stretcher = AVAudioUnitTimePitch()
        Stretcher.pitch = Float(Cents)
        Engine.attach(Player)
        Engine.attach(Stretcher)
        try Engine.connectNode(Player, to: Stretcher, format: Format)
        try Engine.connectNode(Stretcher, to: Engine.mainMixerNode, format: Format)
        try Engine.enableManualRenderingMode(.offline, format: Format, maximumFrameCount: 4_096)
        try Engine.start()
        Player.scheduleBuffer(Source, completionCallbackType: .dataRendered, completionHandler: nil)
        try Player.playAudio()
        let Output = try #require(AVAudioPCMBuffer(pcmFormat: Engine.manualRenderingFormat, frameCapacity: 4_096))
        var Rendered = [Float]()
        while Rendered.count < Int(Frames)
        {
            guard try Engine.renderOffline(4_096, to: Output) == .success else
            {
                break
            }
            let Channel = try #require(Output.floatChannelData?[0])
            Rendered.append(contentsOf: UnsafeBufferPointer(start: Channel, count: Int(Output.frameLength)))
        }
        Engine.stop()
        // The stretcher takes a moment to settle, so the first and last tenths are left out.
        let Middle = Array(Rendered[Rendered.count / 10 ..< Rendered.count * 9 / 10])
        let Rises = zip(Middle, Middle.dropFirst()).filter{$0 < 0 && $1 >= 0}.count
        return Double(Rises) / (Double(Middle.count) / Rate)
    }
}
