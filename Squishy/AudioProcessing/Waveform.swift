//
//  Waveform.swift
//  Squishy
//
//  Created by Stuart Rankin on 12/1/26.
//

import SwiftUI

/// Draws audio samples (such as an audio file's waveform from `WaveformReader`) as a red line across all the space it is given.
/// With no samples, it draws a sine wave whose period is a fifteenth of the width, and whose waves travel steadily from left to right.
struct Waveform: View
{
    /// The samples to draw, each from -1 to 1. `nil` (or empty) shows the moving sine wave.
    var Samples: [Float]? = nil

    /// How many sine waves pass a point each second.
    static let WavesPerSecond = 1.0

    var body: some View
    {
        let ShowsSine = Samples?.isEmpty ?? true
        // Redrawn every frame while the sine wave shows, each time starting a little further along a wave, so the waves seem to
        // move. Samples stand still, so the timeline is paused for them.
        TimelineView(.animation(paused: !ShowsSine))
        {
            Context in
            // Fills exactly the space the layout gives it, scaled to fit: `strokeBorder` keeps the whole thickness of the line
            // inside that space, so the peaks and troughs are not cut off and nothing spills over.
            WaveformShape(Samples: Samples,
                          Phase: WaveformShape.Phase(At: Context.date.timeIntervalSinceReferenceDate,
                                                     WavesPerSecond: Self.WavesPerSecond))
                .strokeBorder(.red, lineWidth: 2)
        }
    }
}

#Preview
{
    Waveform()
        .frame(width: 512, height: 64)
}
