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
}
