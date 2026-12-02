//
//  BottomBar.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import SwiftUI

/// The bar along the bottom of the window, with the Play and Pause buttons. It adds to the window's height rather than taking room
/// from the waveform.
struct BottomBar: View
{
    let Playback: AudioPlayback
    /// Called after Clear has removed the file, for what else going back to the start needs (putting the window back to its
    /// starting size).
    var OnClear: () -> Void = {}
    /// What has been typed in the sample size box.
    @State private var SampleSizeText = ""

    /// The sample size typed, if it is a whole number of 1 or more.
    private var SampleSize: Int?
    {
        guard let Size = Int(SampleSizeText.trimmingCharacters(in: .whitespaces)), Size > 0 else
        {
            return nil
        }
        return Size
    }

    var body: some View
    {
        HStack
        {
            Button("Play", systemImage: "play.fill")
            {
                Playback.Play()
            }
            // Nothing to play until a file is dropped.
            .disabled(Playback.IsPlaying || Playback.File == nil)
            .help("Play the audio file.")
            Button("Pause", systemImage: "pause.fill")
            {
                Playback.Pause()
            }
            .disabled(!Playback.IsPlaying)
            .help("Pause the audio file.")
            Button("Clear", systemImage: "xmark.circle")
            {
                Playback.Clear()
                OnClear()
            }
            .disabled(Playback.File == nil)
            .help("Remove the audio file and go back to the starting view and window size.")
            Divider()
                .frame(height: 20)
            // The sample size for the rolling mean: how many frames are averaged.
            TextField("Size", text: $SampleSizeText)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 50)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .disabled(Playback.Samples == nil)
                .onSubmit
                {
                    if let SampleSize
                    {
                        Playback.ApplyRolling(Window: SampleSize)
                    }
                }
                .help("The number of samples averaged by the rolling mean.")
            Button("Rolling")
            {
                if let SampleSize
                {
                    Playback.ApplyRolling(Window: SampleSize)
                }
            }
            // Needs a waveform to work on and a sample size of 1 or more.
            .disabled(Playback.Samples == nil || SampleSize == nil)
            .help("Apply a rolling mean of that sample size to the waveform, from its start to its end, and show and play the result.")
            Button("Reset", systemImage: "arrow.counterclockwise")
            {
                Playback.ResetRolling()
            }
            .disabled(Playback.Rolling == nil)
            .help("Go back to the original, unaltered waveform.")
            if Playback.IsApplyingRolling
            {
                ProgressView()
                    .controlSize(.small)
            }
            if let Problem = Playback.Problem
            {
                Text(Problem)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(2)
            }
            Spacer()
            // How far playback has got and how long the file is, such as "0:12 / 1:19". Redrawn every frame while playing, so the
            // time keeps up; still while paused.
            if Playback.File != nil
            {
                TimelineView(.animation(paused: !Playback.IsPlaying))
                {
                    _ in
                    // In playing time at the current stretch, so the length grows as the window widens and shrinks as it narrows.
                    Text(PlaybackTime.Text(Elapsed: Playback.Elapsed(), Of: Playback.PlayingLength))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Elapsed time and length")
                }
            }
        }
        .labelStyle(.iconOnly)
        .padding()
        .background(.bar)
    }
}

#Preview
{
    BottomBar(Playback: AudioPlayback())
}
