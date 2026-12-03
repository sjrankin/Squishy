//
//  AudioEngineEvent.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

/// What `AudioEngineWorker` tells `AudioPlayback` about a run of playing, numbered as in `AudioEngineCommand.Play`.
nonisolated enum AudioEngineEvent: Sendable
{
    /// The sound has started.
    case Started(Run: Int)
    /// The sound has played to the end of the file.
    case Ended(Run: Int)
    /// The sound could not be played, for this reason.
    case Failed(Run: Int, Reason: String)
    /// The waveform of the sound with the rolling mean applied, as made by `WaveformReader.Envelope`. `Request` is the number given
    /// in `AudioEngineCommand.SetRolling`, so one for a rolling mean since replaced or reset can be ignored.
    case Waveform(Request: Int, Samples: [Float])
    /// The rolling mean could not be made (out of memory), so the original sound is still the one that plays.
    case RollingFailed(Request: Int)
    /// The spectrogram of the sound, as asked for by `AudioEngineCommand.Analyze` (empty if there is no sound to analyze).
    case Analyzed(Request: Int, Grid: Spectrogram)
}
