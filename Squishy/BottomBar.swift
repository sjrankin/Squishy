//
//  BottomBar.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import SwiftUI

/// The bar along the bottom of the window, with the Play, Pause and Repeat buttons and the rolling mean controls. It adds to the window's height rather than taking room
/// from the waveform.
struct BottomBar: View
{
    @Bindable var Playback: AudioPlayback
    /// True while a 3D view shows, so there is a view to reset.
    var CanResetView = false
    /// True while the window is some other size than the default one.
    var CanSetDefaultSize = false
    /// Called to put the 3D view back to its starting angle and zoom.
    var OnResetView: () -> Void = {}
    /// Called to make the window's size now the default one.
    var OnSetDefaultSize: () -> Void = {}

    /// The sample size typed, if it is a whole number of 1 or more.
    private var SampleSize: Int?
    {
        guard let Size = Int(Playback.SampleSizeText.trimmingCharacters(in: .whitespaces)), Size > 0 else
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
            .help(Hint.Play(HasFile: Playback.File != nil, IsPlaying: Playback.IsPlaying))
            Button("Pause", systemImage: "pause.fill")
            {
                Playback.Pause()
            }
            .disabled(!Playback.IsPlaying)
            .help(Hint.Pause(IsPlaying: Playback.IsPlaying))
            // Stays pressed while on.
            Toggle("Repeat", systemImage: "repeat", isOn: $Playback.Repeats)
                .toggleStyle(.button)
                .help(Hint.Repeat)
            Divider()
                .frame(height: 20)
            // The sample size for the rolling mean: how many frames are averaged.
            TextField("Size", text: $Playback.SampleSizeText)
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
                .help(Hint.SampleSize(HasWaveform: Playback.Samples != nil))
            Button("Rolling")
            {
                if let SampleSize
                {
                    Playback.ApplyRolling(Window: SampleSize)
                }
            }
            // Needs a waveform to work on and a sample size of 1 or more.
            .disabled(Playback.Samples == nil || SampleSize == nil)
            .help(Hint.Rolling(HasWaveform: Playback.Samples != nil, HasSize: SampleSize != nil))
            Button("Reset", systemImage: "arrow.counterclockwise")
            {
                Playback.ResetRolling()
            }
            .disabled(Playback.Rolling == nil)
            .help(Hint.ResetRolling(IsApplied: Playback.Rolling != nil))
            if Playback.IsApplyingRolling
            {
                ProgressView()
                    .controlSize(.small)
            }
            Divider()
                .frame(height: 20)
            // The section for going back to normal: the 3D view's angle, and the size that counts as 1.00. Neither resizes the window.
            Button("Reset View", systemImage: "rotate.3d", action: OnResetView)
                .disabled(!CanResetView)
                .help(Hint.ResetView(IsAvailable: CanResetView))
            Button("Set Default Size", systemImage: "aspectratio", action: OnSetDefaultSize)
                .disabled(!CanSetDefaultSize)
                .help(Hint.SetDefaultSize(IsAvailable: CanSetDefaultSize))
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
                    TimeReadout(Elapsed: Playback.Elapsed(), Length: Playback.PlayingLength)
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
