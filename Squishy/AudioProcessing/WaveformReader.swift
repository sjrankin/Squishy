//
//  WaveformReader.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import Accelerate
import AVFoundation

/// Reads an audio file into the shape of its waveform: the loudest and quietest point of each short stretch of the sound, which is
/// all that can be seen at any width a window can be, and far fewer numbers than the file's samples.
nonisolated enum WaveformReader
{
    /// How many stretches the sound is cut into. Each gives two values, its highest and lowest point.
    static let Stretches = 4096

    /// How many frames are read from the file at a time.
    private static let ChunkFrames: AVAudioFrameCount = 65_536

    /// Reads a file's waveform, away from the main thread.
    /// - Parameter File: An audio file AVFoundation can read.
    /// - Parameter Stretches: How many stretches to cut the sound into (fewer for a very short sound, one per frame).
    /// - Returns: For each stretch in order, its highest then its lowest point, from -1 to 1. The channels are mixed together, and
    ///   the whole is scaled so its loudest point reaches 1 (or -1), so quiet recordings can still be seen. Empty for a file with no
    ///   sound in it.
    /// - Throws: If the file cannot be read, or the task is cancelled.
    @concurrent static func Envelope(of File: URL, Stretches: Int = Stretches) async throws -> [Float]
    {
        let Granted = File.startAccessingSecurityScopedResource()
        defer
        {
            if Granted
            {
                File.stopAccessingSecurityScopedResource()
            }
        }
        let Audio = try AVAudioFile(forReading: File)
        let Total = Audio.length
        guard Total > 0, Stretches > 0,
              let Buffer = AVAudioPCMBuffer(pcmFormat: Audio.processingFormat, frameCapacity: ChunkFrames) else
        {
            return []
        }
        let Count = Int(min(Int64(Stretches), Total))
        var Highs = [Float](repeating: -.greatestFiniteMagnitude, count: Count)
        var Lows = [Float](repeating: .greatestFiniteMagnitude, count: Count)
        let ChannelCount = Int(Audio.processingFormat.channelCount)
        var Frame: Int64 = 0
        while Frame < Total
        {
            try Task.checkCancellation()
            do
            {
                try Audio.read(into: Buffer, frameCount: ChunkFrames)
            }
            catch where Frame > 0
            {
                // Some files (such as Ogg Vorbis) say they are a little longer than they are, and reading past their real end
                // fails. What has been read is the whole sound.
                break
            }
            let Read = Int(Buffer.frameLength)
            guard Read > 0, let Channels = Buffer.floatChannelData else
            {
                break
            }
            Accumulate(Mixed(Channels, Count: Read, ChannelCount: ChannelCount), At: Frame, Count: Count, Total: Total,
                       Highs: &Highs, Lows: &Lows)
            Frame += Int64(Read)
        }
        return Interleaved(Highs: Highs, Lows: Lows)
    }

    /// The waveform of a sound already in memory, such as one with a rolling mean applied.
    /// - Parameter Audio: The sound.
    /// - Parameter Stretches: How many stretches to cut the sound into (fewer for a very short sound, one per frame).
    /// - Returns: As `Envelope(of:Stretches:)` gives it, scaled to its own loudest point.
    static func Envelope(of Audio: DecodedAudio, Stretches: Int = Stretches) -> [Float]
    {
        let Total = Int64(Audio.Frames.frameLength)
        guard Total > 0, Stretches > 0, let Channels = Audio.Frames.floatChannelData else
        {
            return []
        }
        let Count = Int(min(Int64(Stretches), Total))
        var Highs = [Float](repeating: -.greatestFiniteMagnitude, count: Count)
        var Lows = [Float](repeating: .greatestFiniteMagnitude, count: Count)
        Accumulate(Mixed(Channels, Count: Int(Total), ChannelCount: Int(Audio.Frames.format.channelCount)), At: 0, Count: Count,
                   Total: Total, Highs: &Highs, Lows: &Lows)
        return Interleaved(Highs: Highs, Lows: Lows)
    }

    /// The channels mixed into one, with Accelerate: a frame at a time in plain Swift is many times slower.
    private static func Mixed(_ Channels: UnsafePointer<UnsafeMutablePointer<Float>>, Count Read: Int, ChannelCount: Int) -> [Float]
    {
        var Mono = [Float](UnsafeBufferPointer(start: Channels[0], count: Read))
        if ChannelCount > 1
        {
            for Channel in 1 ..< ChannelCount
            {
                vDSP.add(Mono, UnsafeBufferPointer(start: Channels[Channel], count: Read), result: &Mono)
            }
            vDSP.multiply(1 / Float(ChannelCount), Mono, result: &Mono)
        }
        return Mono
    }

    /// Takes the highest and lowest of each stretch's run of frames in a run of the sound, also with Accelerate.
    /// - Parameter Mono: The frames, mixed into one channel.
    /// - Parameter Frame: Where in the whole sound the first of them is.
    private static func Accumulate(_ Mono: [Float], At Frame: Int64, Count: Int, Total: Int64, Highs: inout [Float], Lows: inout [Float])
    {
        var Index = 0
        while Index < Mono.count
        {
            let Stretch = Self.Stretch(Of: Frame + Int64(Index), Count: Count, Total: Total)
            let NextStart = Self.FirstFrame(Of: Stretch + 1, Count: Count, Total: Total)
            let End = min(Mono.count, max(Int(NextStart - Frame), Index + 1))
            let Run = Mono[Index ..< End]
            Highs[Stretch] = max(Highs[Stretch], vDSP.maximum(Run))
            Lows[Stretch] = min(Lows[Stretch], vDSP.minimum(Run))
            Index = End
        }
    }

    /// The stretch a frame falls in.
    /// - Parameter Frame: The frame, from 0.
    /// - Parameter Count: How many stretches the sound is cut into.
    /// - Parameter Total: How many frames the sound has.
    static func Stretch(Of Frame: Int64, Count: Int, Total: Int64) -> Int
    {
        min(Int(Frame * Int64(Count) / Total), Count - 1)
    }

    /// The first frame of a stretch: the opposite of `Stretch(Of:)`.
    static func FirstFrame(Of Stretch: Int, Count: Int, Total: Int64) -> Int64
    {
        (Int64(Stretch) * Total + Int64(Count) - 1) / Int64(Count)
    }

    /// The highs and lows of the stretches, one after the other, scaled so the loudest point reaches 1 (or -1). Stretches that got
    /// no frames are silent.
    static func Interleaved(Highs: [Float], Lows: [Float]) -> [Float]
    {
        var Values = [Float]()
        Values.reserveCapacity(Highs.count * 2)
        for (High, Low) in zip(Highs, Lows)
        {
            let Heard = High >= Low
            Values.append(Heard ? High : 0)
            Values.append(Heard ? Low : 0)
        }
        let Loudest = Values.map(abs).max() ?? 0
        guard Loudest > 0 else
        {
            return Values
        }
        return Values.map{$0 / Loudest}
    }
}
