//
//  ContentView.swift
//  Squishy
//
//  Created by Stuart Rankin on 12/1/26.
//

import AppKit
import SwiftUI

struct ContentView: View
{
    @State var VerticalScale: Double = 1.0
    @State var HorizontalScale: Double = 1.0
    @State private var Playback = AudioPlayback()
    /// The size of the waveform area (everything above the bottom bar) now, as measured.
    @State private var AreaSize: CGSize = .zero
    /// The size of the waveform itself, so a click on it can be turned into a place in the sound.
    @State private var WaveformSize: CGSize = .zero
    /// The window this view is in, so it can be resized.
    @State private var HostWindow: NSWindow? = nil
    /// True once the window has been given its starting size, which is done once, when it opens.
    @State private var HasStartingSize = false
    /// True while files are being dragged over the window, so it can show it will take them.
    @State private var IsDropTarget = false

    var body: some View
    {
        // The bottom bar goes under the waveform area and adds to the window's height. The waveform area keeps its own sizes, and
        // the scales are worked out from it alone (the window's height less the bar's).
        VStack(spacing: 0)
        {
            // The file name, the waveform and its scales: everything above the bottom bar.
            HStack
            {
                // Turned to read upward, and given the room it needs turned, so the waveform starts beside it, not under it.
                SidewaysLayout
                {
                    Text(VerticalScale, format: .number.precision(.fractionLength(2)))
                        .monospacedDigit()
                        .bold()
                        .rotationEffect(Angle(degrees: 270.0))
                }
                VStack
                {
                    HStack
                    {
                        Text(Playback.FileTitle)
                            .foregroundStyle(Playback.File == nil ? .secondary : .primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                    }
                    // The waveform takes all the space between the file name and the scale, and scales itself to fit it.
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
                        // Shows that the dropped file's waveform is on its way; a long file takes a moment to read.
                        .overlay
                        {
                            if Playback.IsReadingWaveform
                            {
                                ProgressView("Reading waveform…")
                                    .padding()
                                    .background(.regularMaterial, in: .rect(cornerRadius: 8))
                            }
                        }
                        .onGeometryChange(for: CGSize.self)
                        {
                            Geometry in
                            Geometry.size
                        }
                        action:
                        {
                            NewSize in
                            WaveformSize = NewSize
                        }
                        // The whole area of the waveform takes clicks, not only the line itself.
                        .contentShape(.rect)
                        // A click moves the playhead to where it is; a double click puts the window back to the size it opened
                        // at. Gestures rather than a Button, because the place clicked and the number of clicks matter. The double
                        // click comes first, so its first click does not also move the playhead.
                        .gesture(TapGesture(count: 2).exclusively(before: SpatialTapGesture()).onEnded
                        {
                            Tap in
                            switch Tap
                            {
                                case .first:
                                    RestoreStartingSize()

                                case .second(let Click):
                                    // Inset by half the waveform's 2-point line, as the playhead is.
                                    Playback.Seek(To: PlayheadShape.Progress(AtX: Click.location.x,
                                                                             In: CGRect(origin: .zero, size: WaveformSize), Inset: 1))
                            }
                        })
                        .help("Click to move the playhead there. Double-click to return the window to its starting size.")
                    HStack
                    {
                        Spacer()
                        Text(HorizontalScale, format: .number.precision(.fractionLength(2)))
                            .monospacedDigit()
                            .bold()
                        Spacer()
                    }
                }
            }
            .padding()
            // Starts at StartingSize, and follows the window as the user resizes it, down to MinimumSize.
            .frame(minWidth: Self.MinimumSize.width, idealWidth: Self.StartingSize.width, maxWidth: .infinity,
                   minHeight: Self.MinimumSize.height, idealHeight: Self.StartingSize.height, maxHeight: .infinity)
            // The scales follow the window as it is stretched or compressed: 1 at the starting size, 2 at twice it, and so on.
            // Measured here, above the bottom bar, so the bar's height is not counted.
            .onGeometryChange(for: CGSize.self)
            {
                Geometry in
                Geometry.size
            }
            action:
            {
                NewSize in
                AreaSize = NewSize
                let Scale = WindowScale(Size: NewSize, Starting: Self.StartingSize)
                HorizontalScale = Scale.Horizontal
                // The music is stretched in time as the window is stretched across: wider plays slower, narrower faster, at the
                // same pitch.
                Playback.SetStretch(Scale.Horizontal)
                // And its pitch follows the window's height: taller is higher, shorter lower, at the same speed.
                Playback.SetPitch(Scale.Vertical)
                VerticalScale = Scale.Vertical
                SetStartingSize()
            }
            // An audio file dropped anywhere above the bottom bar (the waveform and around it) becomes the file to play. Other files
            // are refused, and go back where they came from.
            .contentShape(.rect)
            .dropDestination(for: URL.self)
            {
                Files, _ in
                Playback.Load(Files)
            }
            isTargeted:
            {
                Targeted in
                IsDropTarget = Targeted
            }
            .overlay
            {
                if IsDropTarget
                {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.tint, lineWidth: 3)
                        .padding(4)
                }
            }
            Divider()
            // Clear goes back to how the window started: no file, and the starting size.
            BottomBar(Playback: Playback, OnClear: RestoreStartingSize)
        }
        .background
        {
            WindowReader
            {
                Window in
                HostWindow = Window
                SetStartingSize()
            }
        }
    }

    /// Puts the window back to the size it opened at (the waveform area at its starting size), animated. Used by a double click on
    /// the waveform and by Clear.
    private func RestoreStartingSize()
    {
        if let HostWindow
        {
            WindowSizer.Resize(HostWindow, PartSize: AreaSize, To: Self.StartingSize, Animate: true)
        }
    }

    /// Gives the window its starting size, once, as soon as both the window and the waveform area's size are known. The system may
    /// open the window at a size remembered from an earlier launch; this puts it back to the waveform area's starting size, with
    /// the bottom bar (and the title bar) added on.
    private func SetStartingSize()
    {
        guard !HasStartingSize,
              let HostWindow,
              AreaSize.width > 0,
              AreaSize.height > 0 else
        {
            return
        }
        HasStartingSize = true
        WindowSizer.Resize(HostWindow, PartSize: AreaSize, To: Self.StartingSize, Animate: false)
    }

    /// The size of the waveform area (the window less the bottom bar) when the window opens.
    static let StartingSize = CGSize(width: 512, height: 256)

    /// The smallest the waveform area can be made, so the labels and waveform still fit.
    static let MinimumSize = CGSize(width: 256, height: 128)
}

#Preview
{
    ContentView()
}
