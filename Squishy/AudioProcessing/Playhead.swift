//
//  Playhead.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import SwiftUI

/// A line over the waveform that shows how far playback has got. It moves across smoothly while the audio plays, and stays where
/// playback was paused.
struct Playhead: View
{
    let Playback: AudioPlayback

    var body: some View
    {
        // Redrawn every frame while playing, to follow the sound; still while paused.
        TimelineView(.animation(paused: !Playback.IsPlaying))
        {
            _ in
            // Inset by half the waveform's 2-point line, as the waveform is, so the playhead reaches its ends exactly.
            PlayheadShape(Progress: Playback.Progress(), Inset: 1)
                .stroke(.tint, lineWidth: 2)
        }
        // Clicks go through to the waveform (a double click there resizes the window).
        .allowsHitTesting(false)
    }
}
