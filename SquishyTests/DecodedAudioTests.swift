//
//  DecodedAudioTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation
@testable import Squishy
import Testing

struct DecodedAudioTests
{
    @Test func AnOggFileIsReadToItsRealEnd() throws
    {
        // AVFoundation says ShortTone.oga has 22,050 frames; 21,922 is how many there really are.
        let Audio = try DecodedAudio(File: try #require(TestBundle.File("ShortTone.oga")))
        #expect(Audio.Frames.frameLength == 21_922)
        #expect(Audio.Frames.format.channelCount == 2)
    }

    @Test func TheRestStartsAtTheFrameAskedFor() throws
    {
        let Audio = try DecodedAudio(File: try #require(TestBundle.File("ShortTone.oga")))
        let Rest = try #require(Audio.Rest(From: 10_000))
        #expect(Rest.frameLength == 11_922)
        let Whole = try #require(Audio.Frames.floatChannelData)
        let Part = try #require(Rest.floatChannelData)
        #expect(Part[0][0] == Whole[0][10_000])
        #expect(Part[1][11_921] == Whole[1][21_921])
        #expect(Audio.Rest(From: 21_922) == nil)
        #expect(Audio.Rest(From: -5)?.frameLength == 21_922)
    }
}
