//
//  TimeReadout.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// How far playback has got and how long the file is: on one line, such as "0:12 / 1:19", or, where there is no room for that, the
/// time elapsed above the length.
struct TimeReadout: View
{
    let Elapsed: Double
    let Length: Double

    var body: some View
    {
        ViewThatFits(in: .horizontal)
        {
            Text(PlaybackTime.Text(Elapsed: Elapsed, Of: Length))
                .fixedSize()
            VStack(alignment: .trailing)
            {
                Text(PlaybackTime.Text(Elapsed, WithHours: Length >= 3_600))
                Text(PlaybackTime.Text(Length))
            }
            .font(.caption)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .fixedSize(horizontal: false, vertical: true)
        }
        // No taller than the bar's dividers, even on two lines (which reach a little into the bar's padding). A taller bar would
        // take height from the waveform, and so change the pitch.
        .frame(height: 20)
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Elapsed time and length")
        .accessibilityValue(PlaybackTime.Text(Elapsed: Elapsed, Of: Length))
    }
}
