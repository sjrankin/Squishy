//
//  WaveformDisplay.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// The sound as the chosen style shows it: the flat waveform with its playhead, the Frequency Circle, or one of the 3D views.
struct WaveformDisplay: View
{
    let Playback: AudioPlayback
    let Style: WaveformStyle
    /// Goes up each time a 3D view is to go back to its starting angle and zoom.
    var ViewResets = 0

    var body: some View
    {
        switch Style
        {
            case .Flat:
                // The dropped file's waveform once it has been read; the moving sine wave until then.
                Waveform(Samples: Playback.Samples)
                    // The playhead, over the file's waveform (not over the sine wave, which is not a file).
                    .overlay
                    {
                        if Playback.Samples?.isEmpty == false
                        {
                            Playhead(Playback: Playback)
                        }
                    }

            case .Circle:
                FrequencyCircle(Playback: Playback)

            case .Ribbon, .Surface, .Disc, .Sphere:
                // Made again for each style, so each starts with its own camera.
                Waveform3D(Playback: Playback, Style: Style, ViewResets: ViewResets)
                    .id(Style)
        }
    }
}
