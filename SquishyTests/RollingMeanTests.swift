//
//  RollingMeanTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/2/26.
//

import AVFoundation
@testable import Squishy
import Testing

struct RollingMeanTests
{
    @Test func AveragesEachValueWithTheOnesBeforeIt()
    {
        let Means = RollingMean.Apply(to: [1, 2, 3, 4, 5, 6], Window: 3)
        // The first two have fewer than 3 values behind them, so they are the mean of what there is.
        #expect(Means == [1, 1.5, 2, 3, 4, 5])
    }

    @Test func ASampleSizeOfOneChangesNothing()
    {
        #expect(RollingMean.Apply(to: [1, -2, 3], Window: 1) == [1, -2, 3])
        #expect(RollingMean.Apply(to: [1, -2, 3], Window: 0) == [1, -2, 3])
    }

    @Test func ASampleSizeLongerThanTheSoundIsTheRunningMean()
    {
        #expect(RollingMean.Apply(to: [2, 4, 6], Window: 100) == [2, 3, 4])
    }

    @Test func NothingGivesNothing()
    {
        #expect(RollingMean.Apply(to: [], Window: 5).isEmpty)
    }

    @Test func ASteadyValueStaysSteady()
    {
        let Means = RollingMean.Apply(to: [Float](repeating: 0.25, count: 1000), Window: 64)
        #expect(Means.allSatisfy{abs($0 - 0.25) < 0.0001})
    }

    @Test func ASoundHasItsRollingMeanAppliedToEveryChannel() throws
    {
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: 4))
        Buffer.frameLength = 4
        let Channels = try #require(Buffer.floatChannelData)
        for Frame in 0 ..< 4
        {
            Channels[0][Frame] = Float(Frame + 1)
            Channels[1][Frame] = Float(10 * (Frame + 1))
        }
        let Rolled = try #require(DecodedAudio(Frames: Buffer).WithRollingMean(Window: 2))
        let Out = try #require(Rolled.Frames.floatChannelData)
        #expect(Rolled.Frames.frameLength == 4)
        #expect(Array(UnsafeBufferPointer(start: Out[0], count: 4)) == [1, 1.5, 2.5, 3.5])
        #expect(Array(UnsafeBufferPointer(start: Out[1], count: 4)) == [10, 15, 25, 35])
        // The original is not touched, so Reset can go back to it.
        #expect(Channels[0][3] == 4)
    }

    @Test func ASmoothedWaveformIsFlatterThanTheOriginal() throws
    {
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: 8_192))
        Buffer.frameLength = 8_192
        let Samples = try #require(Buffer.floatChannelData?[0])
        // Alternating +1 and -1 averages out to nearly nothing.
        for Frame in 0 ..< 8_192
        {
            Samples[Frame] = Frame.isMultiple(of: 2) ? 1 : -1
        }
        let Rolled = try #require(DecodedAudio(Frames: Buffer).WithRollingMean(Window: 8))
        let Out = try #require(Rolled.Frames.floatChannelData?[0])
        #expect((16 ..< 8_192).allSatisfy{abs(Out[$0]) < 0.001})
    }
}
