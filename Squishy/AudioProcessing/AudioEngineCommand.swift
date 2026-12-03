//
//  AudioEngineCommand.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation

/// What `AudioPlayback` asks `AudioEngineWorker` to do. The commands are carried out one at a time, in the order they were given.
nonisolated enum AudioEngineCommand: Sendable
{
    /// Use this file from now on (the app already holds permission to read it).
    case Open(URL)
    /// Play from this frame. `Run` numbers the request, so the main actor can tell which run a later event belongs to.
    case Play(From: AVAudioFramePosition, Run: Int)
    /// Stop playing.
    case Stop
    /// Stop playing and let go of the file.
    case Close
    /// Play this many times faster than normal (2 is twice as fast, 0.5 half as fast), keeping the pitch.
    case SetRate(Double)
    /// Raise (or, below 0, lower) the pitch by this many cents (100 to a semitone, 1200 to an octave), keeping the speed.
    case SetPitch(Double)
    /// Play (and make the waveform of) the file's sound with a rolling mean of this many frames applied, from the original sound
    /// each time; `nil` goes back to the original. `Request` numbers the command, so the waveform reported for it can be matched.
    case SetRolling(Window: Int?, Request: Int)
    /// Work out the spectrogram of the sound that plays now (with any rolling mean applied) and report it. `Request` numbers the
    /// command, so a spectrogram of a sound since changed can be ignored.
    case Analyze(Request: Int)
}
