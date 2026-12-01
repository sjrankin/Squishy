//
//  WaveformReaderTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation
import Foundation
@testable import Squishy
import Testing

struct WaveformReaderTests
{
    /// An audio file of a sine wave, in a new folder.
    /// - Parameter Amplitude: How loud, 0 to 1.
    /// - Parameter Channels: 1 or 2. In stereo, the right channel is silent.
    private func MakeTone(Amplitude: Float, Channels: AVAudioChannelCount = 1, Frames: AVAudioFrameCount = 44_100) throws -> URL
    {
        let Folder = FileManager.default.temporaryDirectory.appending(path: "SquishyTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: Folder, withIntermediateDirectories: true)
        let File = Folder.appending(path: "Tone.caf")
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: Channels))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: Frames))
        Buffer.frameLength = Frames
        let Left = try #require(Buffer.floatChannelData?[0])
        for Frame in 0 ..< Int(Frames)
        {
            Left[Frame] = Amplitude * sin(2 * .pi * 440 * Float(Frame) / 44_100)
        }
        let Writer = try AVAudioFile(forWriting: File, settings: Format.settings)
        try Writer.write(from: Buffer)
        return File
    }

    @Test func EachStretchGivesItsHighAndLow() async throws
    {
        let Envelope = try await WaveformReader.Envelope(of: MakeTone(Amplitude: 0.5), Stretches: 100)
        #expect(Envelope.count == 200)
        // Each stretch of a 440 Hz tone holds several waves, so it reaches both the top and the bottom.
        #expect(Envelope.enumerated().allSatisfy{$0.offset % 2 == 0 ? $0.element > 0.9 : $0.element < -0.9})
    }

    @Test func AQuietSoundIsScaledToFill() async throws
    {
        let Envelope = try await WaveformReader.Envelope(of: MakeTone(Amplitude: 0.1), Stretches: 50)
        #expect(abs((Envelope.max() ?? 0) - 1) < 0.01 || abs((Envelope.min() ?? 0) + 1) < 0.01)
    }

    @Test func StereoIsMixedTogether() async throws
    {
        let Envelope = try await WaveformReader.Envelope(of: MakeTone(Amplitude: 0.5, Channels: 2), Stretches: 10)
        #expect(Envelope.count == 20)
        #expect((Envelope.max() ?? 0) > 0.9)
    }

    @Test func AShortSoundHasOneStretchPerFrame() async throws
    {
        let Envelope = try await WaveformReader.Envelope(of: MakeTone(Amplitude: 0.5, Frames: 10), Stretches: 4096)
        #expect(Envelope.count == 20)
    }

    @Test func AnOggVorbisFileThatOverstatesItsLengthIsRead() async throws
    {
        // ShortTone.oga is half a second of 440 Hz in Ogg Vorbis. AVFoundation says it is 22,050 frames long, but only 21,922 can
        // be read; reading the rest fails with "end of file". That must not lose the waveform.
        let File = try #require(TestBundle.File("ShortTone.oga"))
        let Envelope = try await WaveformReader.Envelope(of: File, Stretches: 64)
        #expect(Envelope.count == 128)
        #expect((Envelope.max() ?? 0) > 0.9)
        // It can also be dropped on the window.
        #expect(AudioPlayback.IsAudio(File))
    }

    @Test func EveryFrameFallsInOneStretchInOrder()
    {
        // 10 frames in 4 stretches, and 7 frames in 3: each stretch's first frame is the first one Stretch(Of:) puts in it.
        for (Count, Total) in [(4, Int64(10)), (3, Int64(7)), (5, Int64(5)), (4096, Int64(3_497_472))]
        {
            for Stretch in 0 ..< Count
            {
                let First = WaveformReader.FirstFrame(Of: Stretch, Count: Count, Total: Total)
                #expect(WaveformReader.Stretch(Of: First, Count: Count, Total: Total) == Stretch)
                if First > 0
                {
                    #expect(WaveformReader.Stretch(Of: First - 1, Count: Count, Total: Total) == Stretch - 1)
                }
            }
        }
    }

    @Test func ALongFileIsReadQuickly() async throws
    {
        // Ten seconds of stereo; the plain-Swift version took several seconds for a minute and a half in a Debug build.
        let File = try MakeTone(Amplitude: 0.5, Channels: 2, Frames: 441_000)
        let Clock = ContinuousClock()
        let Took = try await Clock.measure
        {
            _ = try await WaveformReader.Envelope(of: File)
        }
        #expect(Took < .seconds(1))
    }

    @Test func SilenceStaysFlat()
    {
        #expect(WaveformReader.Interleaved(Highs: [0, 0], Lows: [0, 0]) == [0, 0, 0, 0])
        // A stretch that got no frames counts as silent.
        #expect(WaveformReader.Interleaved(Highs: [0.5, -.greatestFiniteMagnitude], Lows: [-0.25, .greatestFiniteMagnitude])
                == [1, -0.5, 0, 0])
    }
}
