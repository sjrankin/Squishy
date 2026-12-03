//
//  FrequencyCircle.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// The sound as a flat ring: time around it, clockwise from the top; pitch outward, low inside and high outside; and color for how
/// loud. The playhead goes around it.
struct FrequencyCircle: View
{
    let Playback: AudioPlayback

    var body: some View
    {
        ZStack
        {
            if let Grid = Playback.Spectrogram, !Grid.IsEmpty
            {
                FrequencyCircleCanvas(Grid: Grid)
                CirclePlayhead(Playback: Playback)
            }
            else if Playback.File == nil
            {
                Text("Drop an audio file to see its frequencies.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay
        {
            if Playback.IsAnalyzing
            {
                ProgressView("Analyzing frequencies…")
                    .padding()
                    .background(.regularMaterial, in: .rect(cornerRadius: 8))
            }
        }
        // Asks for the spectrogram on first showing, and again whenever the sound changes (a new file, or a rolling mean applied or
        // reset).
        .task(id: Playback.NeedsSpectrogram)
        {
            if Playback.NeedsSpectrogram
            {
                Playback.AnalyzeSpectrogram()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Frequency circle")
    }
}
