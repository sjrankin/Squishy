//
//  CirclePlayhead.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// The Frequency Circle's playhead: a line across the ring at the place playback has reached. It goes around while the audio plays,
/// and stays where playback was paused or moved to.
struct CirclePlayhead: View
{
    let Playback: AudioPlayback

    var body: some View
    {
        // Redrawn every frame while playing, to follow the sound; still while paused.
        TimelineView(.animation(paused: !Playback.IsPlaying))
        {
            _ in
            let Shape = CirclePlayheadShape(Progress: Playback.Progress())
            // White under the colored line, so it shows over every color of the ring.
            ZStack
            {
                Shape.stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                Shape.stroke(.black, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        // Clicks go through to the circle under it.
        .allowsHitTesting(false)
    }
}
