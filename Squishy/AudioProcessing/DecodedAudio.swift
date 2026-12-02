//
//  DecodedAudio.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation

/// An audio file decoded into memory, so it can be played from any frame.
///
/// Playing straight from the file is not reliable for every format: an Ogg Vorbis file says it is a little longer than it is, and
/// AVFoundation then plays nothing at all, even from the start; and moving to a frame in the middle of one lands in the wrong place.
/// Reading the file from the start to its real end always works, so that is done once, and playing uses the frames in memory.
nonisolated struct DecodedAudio
{
    /// All of the sound's frames.
    let Frames: AVAudioPCMBuffer

    /// How many frames are read from the file at a time.
    private static let ChunkFrames: AVAudioFrameCount = 65_536

    /// Reads a whole file.
    /// - Throws: If the file cannot be opened or read, or has no sound in it.
    init(File: URL) throws
    {
        let Audio = try AVAudioFile(forReading: File)
        let Format = Audio.processingFormat
        guard let Whole = AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: AVAudioFrameCount(max(Audio.length, 1))),
              let Chunk = AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: Self.ChunkFrames) else
        {
            throw CocoaError(.fileReadCorruptFile)
        }
        while Whole.frameLength < Whole.frameCapacity
        {
            do
            {
                try Audio.read(into: Chunk, frameCount: min(Self.ChunkFrames, Whole.frameCapacity - Whole.frameLength))
            }
            catch where Whole.frameLength > 0
            {
                // Reading past the real end of a file that says it is longer than it is fails: everything has been read.
                break
            }
            guard Chunk.frameLength > 0 else
            {
                break
            }
            Self.Copy(Chunk, From: 0, Count: Chunk.frameLength, Into: Whole, At: Whole.frameLength)
            Whole.frameLength += Chunk.frameLength
        }
        guard Whole.frameLength > 0 else
        {
            throw CocoaError(.fileReadCorruptFile)
        }
        Frames = Whole
    }

    /// Wraps frames that have already been made.
    init(Frames: AVAudioPCMBuffer)
    {
        self.Frames = Frames
    }

    /// The sound with a rolling mean applied to every channel, from its first frame to its last.
    /// - Parameter Window: How many frames are averaged (the sample size).
    /// - Returns: A new sound the same length and format; `nil` if it cannot be made.
    func WithRollingMean(Window: Int) -> DecodedAudio?
    {
        guard let Source = Frames.floatChannelData,
              let Result = AVAudioPCMBuffer(pcmFormat: Frames.format, frameCapacity: Frames.frameLength),
              let Target = Result.floatChannelData else
        {
            return nil
        }
        let Count = Int(Frames.frameLength)
        for Channel in 0 ..< Int(Frames.format.channelCount)
        {
            let Means = RollingMean.Apply(to: Array(UnsafeBufferPointer(start: Source[Channel], count: Count)), Window: Window)
            Target[Channel].update(from: Means, count: Count)
        }
        Result.frameLength = Frames.frameLength
        return DecodedAudio(Frames: Result)
    }

    /// The sound from a frame to the end.
    /// - Parameter Start: The first frame; one past the last frame (or beyond) gives `nil`.
    /// - Returns: A new buffer of those frames, or `nil` if there are none.
    func Rest(From Start: AVAudioFramePosition) -> AVAudioPCMBuffer?
    {
        let First = AVAudioFrameCount(max(Start, 0))
        guard First < Frames.frameLength,
              let Part = AVAudioPCMBuffer(pcmFormat: Frames.format, frameCapacity: Frames.frameLength - First) else
        {
            return nil
        }
        Self.Copy(Frames, From: First, Count: Frames.frameLength - First, Into: Part, At: 0)
        Part.frameLength = Frames.frameLength - First
        return Part
    }

    /// Copies frames from one buffer to another of the same (deinterleaved float) format.
    private static func Copy(_ Source: AVAudioPCMBuffer, From First: AVAudioFrameCount, Count: AVAudioFrameCount,
                             Into Target: AVAudioPCMBuffer, At Offset: AVAudioFrameCount)
    {
        guard let From = Source.floatChannelData, let To = Target.floatChannelData else
        {
            return
        }
        for Channel in 0 ..< Int(Source.format.channelCount)
        {
            (To[Channel] + Int(Offset)).update(from: From[Channel] + Int(First), count: Int(Count))
        }
    }
}
