//
//  Playhead3D.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// Keeps a 3D view's playhead where playback has got to. It moves across smoothly while the audio plays, and stays where playback was
/// paused. It follows the camera, so it stays in place on the shape as the view is turned.
struct Playhead3D: View
{
    let Playback: AudioPlayback
    let Faces: [Face]
    let Camera: SceneCamera
    let Style: WaveformStyle

    /// The most often the sheet is drawn while playing. It redraws part of the shape, so it is drawn less often than the screen
    /// refreshes.
    private static let SecondsBetweenFrames = 1.0 / 30

    var body: some View
    {
        // Redrawn while playing, to follow the sound; still while paused (and redrawn when the camera moves).
        TimelineView(.animation(minimumInterval: Self.SecondsBetweenFrames, paused: !Playback.IsPlaying))
        {
            _ in
            // The place is read here, on each tick, and handed on, so the canvas sees it change and draws again.
            PlayheadCanvas(Faces: Faces, Camera: Camera, Style: Style, Progress: Playback.Progress())
        }
        // Clicks and drags go through to the view under it.
        .allowsHitTesting(false)
    }
}
