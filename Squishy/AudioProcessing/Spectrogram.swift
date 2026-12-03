//
//  Spectrogram.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Accelerate
import AVFoundation

/// How loud each pitch is at points through a sound: a grid with time one way and frequency the other. It is what the Frequency
/// Surface draws, with the loudness as the height.
nonisolated struct Spectrogram: Equatable, Sendable
{
    /// How many points in time, from the start of the sound to the end.
    let Columns: Int
    /// How many bands of pitch, from the lowest to the highest.
    let Rows: Int
    /// The loudness of each band, from 0 (quiet) to 1 (the loudest point of the sound). A column's bands come together, lowest first:
    /// `Values[Column * Rows + Row]`.
    let Values: [Float]

    /// Nothing: no sound, or none that could be analyzed.
    static let Empty = Spectrogram(Columns: 0, Rows: 0, Values: [])

    /// True when there is nothing in the grid.
    var IsEmpty: Bool
    {
        Columns == 0 || Rows == 0
    }

    /// The loudness of one band at one point in time.
    func Value(Column: Int, Row: Int) -> Float
    {
        Values[Column * Rows + Row]
    }

    /// The grid with fewer points, each the loudest of the points it stands for, so peaks are not lost. A grid already as small, or
    /// smaller, stays as it is.
    /// - Parameter Columns: The most points in time.
    /// - Parameter Rows: The most bands of pitch.
    func Reduced(Columns MostColumns: Int, Rows MostRows: Int) -> Spectrogram
    {
        let NewColumns = min(Columns, max(MostColumns, 1))
        let NewRows = min(Rows, max(MostRows, 1))
        guard !IsEmpty, NewColumns < Columns || NewRows < Rows else
        {
            return self
        }
        var Smaller = [Float](repeating: 0, count: NewColumns * NewRows)
        for Column in 0 ..< Columns
        {
            for Row in 0 ..< Rows
            {
                let At = (Column * NewColumns / Columns) * NewRows + Row * NewRows / Rows
                Smaller[At] = max(Smaller[At], Value(Column: Column, Row: Row))
            }
        }
        return Spectrogram(Columns: NewColumns, Rows: NewRows, Values: Smaller)
    }

    /// How many points in time the grid has unless asked for another number.
    static let DefaultColumns = 128
    /// How many bands of pitch the grid has unless asked for another number.
    static let DefaultRows = 48
    /// How many frames each analysis looks at.
    static let WindowSize = 2048
    /// The lowest pitch shown, in hertz.
    static let LowestHertz = 60.0
    /// The highest pitch shown, in hertz (less if the sound's sample rate cannot hold it).
    static let HighestHertz = 16_000.0
    /// How far below the loudest point a band can be, in decibels, and still show above 0.
    static let DynamicRange: Float = 70

    /// The edges of the bands of pitch, the same ratio apart (as musical intervals are), so a band is as wide to the ear at the bottom
    /// as at the top.
    /// - Parameter Rows: How many bands.
    /// - Parameter SampleRate: The sound's frames per second.
    /// - Returns: `Rows + 1` frequencies in hertz, lowest first.
    static func BandEdges(Rows: Int, SampleRate: Double) -> [Double]
    {
        let Highest = max(min(HighestHertz, SampleRate / 2), LowestHertz * 2)
        return (0 ... Rows).map
        {
            LowestHertz * pow(Highest / LowestHertz, Double($0) / Double(max(Rows, 1)))
        }
    }

    /// Works out how loud each pitch is at points through a sound.
    /// - Parameter Audio: The sound.
    /// - Parameter Columns: How many points in time, evenly through the sound.
    /// - Parameter Rows: How many bands of pitch.
    /// - Returns: The grid, scaled so its loudest band is 1; all 0 for a silent sound; `Empty` if there is nothing to analyze.
    static func Analyze(_ Audio: DecodedAudio, Columns: Int = DefaultColumns, Rows: Int = DefaultRows) -> Spectrogram
    {
        let Total = Int(Audio.Frames.frameLength)
        let Size = WindowSize
        let Half = Size / 2
        let Log2N = vDSP_Length(Size.trailingZeroBitCount)
        guard Total > 0, Columns > 0, Rows > 0,
              let Channels = Audio.Frames.floatChannelData,
              let Setup = vDSP_create_fftsetup(Log2N, FFTRadix(kFFTRadix2)) else
        {
            return Empty
        }
        defer
        {
            vDSP_destroy_fftsetup(Setup)
        }
        let Mono = WaveformReader.Mixed(Channels, Count: Total, ChannelCount: Int(Audio.Frames.format.channelCount))
        let Window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: Size, isHalfWindow: false)
        let Rate = Audio.Frames.format.sampleRate
        let Edges = BandEdges(Rows: Rows, SampleRate: Rate)
        let HertzPerBin = Rate / Double(Size)
        // Each band's first and last bin. Bin 0 is the constant offset, not a pitch, so counting starts at 1. A band narrower than a
        // bin (the lowest ones) takes the bin it falls in.
        let Bins: [ClosedRange<Int>] = (0 ..< Rows).map
        {
            let First = min(max(Int(Edges[$0] / HertzPerBin), 1), Half - 1)
            let Last = min(max(Int(Edges[$0 + 1] / HertzPerBin), First), Half - 1)
            return First ... Last
        }
        var Levels = [Float](repeating: 0, count: Columns * Rows)
        var Loudest: Float = 0
        var Frame = [Float](repeating: 0, count: Size)
        for Column in 0 ..< Columns
        {
            // The window is centered on the column's point in time; where it reaches past either end of the sound it is silent.
            let Start = Int((Double(Column) + 0.5) * Double(Total) / Double(Columns)) - Half
            for Index in 0 ..< Size
            {
                let At = Start + Index
                Frame[Index] = At >= 0 && At < Total ? Mono[At] : 0
            }
            vDSP.multiply(Frame, Window, result: &Frame)
            let Magnitudes = Transform(Frame, Setup: Setup, Log2N: Log2N)
            for Row in 0 ..< Rows
            {
                let Loudness = Bins[Row].reduce(Float(0)){max($0, Magnitudes[$1])}
                Loudest = max(Loudest, Loudness)
                Levels[Column * Rows + Row] = Loudness
            }
        }
        // Silence stays flat; there is no loudest point to scale from.
        guard Loudest > 1e-6 else
        {
            return Spectrogram(Columns: Columns, Rows: Rows, Values: [Float](repeating: 0, count: Columns * Rows))
        }
        let Peak = 20 * log10(Loudest)
        let Values = Levels.map
        {
            (Level: Float) -> Float in
            let Down = 20 * log10(max(Level, 1e-9))
            return min(max((Down - (Peak - DynamicRange)) / DynamicRange, 0), 1)
        }
        return Spectrogram(Columns: Columns, Rows: Rows, Values: Values)
    }

    /// The strength of each pitch in a window of the sound, with the Fast Fourier Transform.
    /// - Parameter Frame: The frames, already shaped by the window; a power of two of them.
    /// - Returns: Half as many numbers: bin `n` is the pitch of `n` times the sample rate over the frame count. Bin 0 is not a pitch.
    private static func Transform(_ Frame: [Float], Setup: FFTSetup, Log2N: vDSP_Length) -> [Float]
    {
        let Half = Frame.count / 2
        var Real = [Float](repeating: 0, count: Half)
        var Imaginary = [Float](repeating: 0, count: Half)
        var Magnitudes = [Float](repeating: 0, count: Half)
        Real.withUnsafeMutableBufferPointer
        {
            Reals in
            Imaginary.withUnsafeMutableBufferPointer
            {
                Imaginaries in
                guard let RealStart = Reals.baseAddress, let ImaginaryStart = Imaginaries.baseAddress else
                {
                    return
                }
                var Split = DSPSplitComplex(realp: RealStart, imagp: ImaginaryStart)
                // The frames taken as pairs, even ones to the real parts and odd ones to the imaginary, which is how the real
                // transform wants them.
                Frame.withUnsafeBufferPointer
                {
                    Frames in
                    Frames.withMemoryRebound(to: DSPComplex.self)
                    {
                        Pairs in
                        if let PairStart = Pairs.baseAddress
                        {
                            vDSP_ctoz(PairStart, 2, &Split, 1, vDSP_Length(Half))
                        }
                    }
                }
                vDSP_fft_zrip(Setup, &Split, 1, Log2N, FFTDirection(FFT_FORWARD))
                vDSP_zvabs(&Split, 1, &Magnitudes, 1, vDSP_Length(Half))
            }
        }
        return Magnitudes
    }
}
