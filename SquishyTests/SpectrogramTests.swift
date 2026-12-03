//
//  SpectrogramTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import AVFoundation
@testable import Squishy
import Testing

struct SpectrogramTests
{
    private static let SampleRate = 44_100.0

    /// A sound of one or more sine waves.
    /// - Parameter Hertz: The pitches to add together.
    /// - Parameter Seconds: How long.
    private func MakeSound(Hertz: [Double], Seconds: Double = 1) throws -> DecodedAudio
    {
        let Frames = AVAudioFrameCount(Seconds * Self.SampleRate)
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: Self.SampleRate, channels: 1))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: Frames))
        Buffer.frameLength = Frames
        let Samples = try #require(Buffer.floatChannelData?[0])
        for Frame in 0 ..< Int(Frames)
        {
            let Time = Double(Frame) / Self.SampleRate
            Samples[Frame] = Float(Hertz.reduce(0.0){$0 + sin(2 * .pi * $1 * Time)} / Double(max(Hertz.count, 1)) * 0.5)
        }
        return DecodedAudio(Frames: Buffer)
    }

    /// The band a pitch falls in.
    private func Band(Of Hertz: Double, Rows: Int) -> Int
    {
        let Edges = Spectrogram.BandEdges(Rows: Rows, SampleRate: Self.SampleRate)
        return Edges.lastIndex{$0 <= Hertz} ?? 0
    }

    /// The loudest band in a column.
    private func Loudest(_ Grid: Spectrogram, Column: Int) -> Int
    {
        (0 ..< Grid.Rows).max{Grid.Value(Column: Column, Row: $0) < Grid.Value(Column: Column, Row: $1)} ?? 0
    }

    @Test func TheGridHasTheSizeAskedFor() throws
    {
        let Grid = Spectrogram.Analyze(try MakeSound(Hertz: [440]), Columns: 20, Rows: 12)
        #expect(Grid.Columns == 20)
        #expect(Grid.Rows == 12)
        #expect(Grid.Values.count == 240)
        #expect(Grid.Values.allSatisfy{$0 >= 0 && $0 <= 1})
        // The loudest point is scaled to 1.
        #expect(Grid.Values.max() == 1)
    }

    @Test func APureToneIsLoudestInItsOwnBand() throws
    {
        for Hertz in [200.0, 1000, 5000]
        {
            let Grid = Spectrogram.Analyze(try MakeSound(Hertz: [Hertz]), Columns: 16, Rows: 48)
            let Expected = Band(Of: Hertz, Rows: 48)
            // Within a band of it: the bands are narrow, and a tone can fall near an edge.
            for Column in 2 ..< 14
            {
                #expect(abs(Loudest(Grid, Column: Column) - Expected) <= 1)
            }
        }
    }

    @Test func AHigherToneIsHigherUpTheSurface() throws
    {
        let Low = Spectrogram.Analyze(try MakeSound(Hertz: [300]), Columns: 8, Rows: 48)
        let High = Spectrogram.Analyze(try MakeSound(Hertz: [3000]), Columns: 8, Rows: 48)
        #expect(Loudest(Low, Column: 4) < Loudest(High, Column: 4))
    }

    @Test func TwoTonesShowAsTwoPeaks() throws
    {
        let Grid = Spectrogram.Analyze(try MakeSound(Hertz: [400, 4000]), Columns: 8, Rows: 48)
        let Low = Band(Of: 400, Rows: 48)
        let High = Band(Of: 4000, Rows: 48)
        let Between = (Low + High) / 2
        #expect(Grid.Value(Column: 4, Row: Low) > Grid.Value(Column: 4, Row: Between) + 0.2)
        #expect(Grid.Value(Column: 4, Row: High) > Grid.Value(Column: 4, Row: Between) + 0.2)
    }

    @Test func SilenceStaysFlat() throws
    {
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: Self.SampleRate, channels: 1))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: 8_192))
        Buffer.frameLength = 8_192
        Buffer.floatChannelData?[0].update(repeating: 0, count: 8_192)
        let Grid = Spectrogram.Analyze(DecodedAudio(Frames: Buffer), Columns: 4, Rows: 6)
        #expect(Grid.Values == [Float](repeating: 0, count: 24))
    }

    @Test func ASoundShorterThanTheWindowIsStillAnalyzed() throws
    {
        let Grid = Spectrogram.Analyze(try MakeSound(Hertz: [1000], Seconds: 0.01), Columns: 4, Rows: 8)
        #expect(Grid.Values.count == 32)
        #expect(Grid.Values.contains{$0 > 0})
    }

    @Test func TheBandsGetWiderTheHigherTheyAreByTheSameRatio()
    {
        let Edges = Spectrogram.BandEdges(Rows: 10, SampleRate: Self.SampleRate)
        #expect(Edges.count == 11)
        #expect(abs(Edges[0] - Spectrogram.LowestHertz) < 1e-6)
        #expect(abs(Edges[10] - Spectrogram.HighestHertz) < 1e-6)
        let Ratios = zip(Edges, Edges.dropFirst()).map{$1 / $0}
        #expect(Ratios.allSatisfy{abs($0 - Ratios[0]) < 1e-9})
    }

    @Test func ALowSampleRateLimitsTheTopBand()
    {
        let Edges = Spectrogram.BandEdges(Rows: 4, SampleRate: 8_000)
        #expect(abs((Edges.last ?? 0) - 4_000) < 1e-6)
    }

    @Test func ARollingMeanTakesTheHighPitchesOutOfTheSurface() throws
    {
        // A high tone (8 kHz) is mostly averaged away by a rolling mean of 8 samples, while a low one (200 Hz) hardly changes.
        let Sound = try MakeSound(Hertz: [200, 8000])
        let Rolled = try #require(Sound.WithRollingMean(Window: 8))
        let Before = Spectrogram.Analyze(Sound, Columns: 8, Rows: 48)
        let After = Spectrogram.Analyze(Rolled, Columns: 8, Rows: 48)
        let High = Band(Of: 8000, Rows: 48)
        let Low = Band(Of: 200, Rows: 48)
        #expect(Loudest(After, Column: 4) <= Low + 1)
        #expect(Before.Value(Column: 4, Row: High) > After.Value(Column: 4, Row: High) + 0.1)
    }

    @Test func AReducedGridKeepsThePeaks()
    {
        var Values = [Float](repeating: 0.1, count: 8 * 6)
        // One loud point, at column 5 and row 4.
        Values[5 * 6 + 4] = 1
        let Smaller = Spectrogram(Columns: 8, Rows: 6, Values: Values).Reduced(Columns: 4, Rows: 3)
        #expect(Smaller.Columns == 4)
        #expect(Smaller.Rows == 3)
        #expect(Smaller.Value(Column: 2, Row: 2) == 1)
        #expect(Smaller.Values.filter{$0 == 1}.count == 1)
    }

    @Test func ASmallGridIsNotReduced()
    {
        let Grid = Spectrogram(Columns: 3, Rows: 2, Values: [0, 1, 0, 1, 0, 1])
        #expect(Grid.Reduced(Columns: 64, Rows: 24) == Grid)
        #expect(Spectrogram.Empty.Reduced(Columns: 4, Rows: 4) == .Empty)
    }

    @Test func TheSurfaceDrawnWhileTurningHasFarFewerCells()
    {
        let Full = Spectrogram(Columns: Spectrogram.DefaultColumns, Rows: Spectrogram.DefaultRows,
                               Values: [Float](repeating: 0.5, count: Spectrogram.DefaultColumns * Spectrogram.DefaultRows))
        let Turning = Full.Reduced(Columns: SurfaceGeometry.TurningColumns, Rows: SurfaceGeometry.TurningRows)
        #expect(SurfaceGeometry.Faces(Turning).count * 4 <= SurfaceGeometry.Faces(Full).count)
    }

    @Test func NothingGivesAnEmptyGrid() throws
    {
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: Self.SampleRate, channels: 1))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: 16))
        #expect(Spectrogram.Analyze(DecodedAudio(Frames: Buffer)).IsEmpty)
        #expect(Spectrogram.Empty.IsEmpty)
    }
}
