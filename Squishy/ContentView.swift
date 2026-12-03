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
    /// The size of the waveform area that counts as normal: both scales are 1 there, and a double click or Clear returns to it. It
    /// is the starting size until the Set Default Size button makes it another, which is remembered for later launches.
    @State private var DefaultSize = ContentView.SizeStore.Load()
    /// True once the window has been given its starting size, which is done once, when it opens.
    @State private var HasStartingSize = false
    /// True while files are being dragged over the window, so it can show it will take them.
    @State private var IsDropTarget = false
    /// How the sound is shown: the flat waveform, the Frequency Circle, or one of the 3D views.
    @State private var Style = WaveformStyle.Flat
    /// Goes up each time the Reset View button is pressed.
    @State private var ViewResets = 0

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
                            .help(Hint.FileName(HasFile: Playback.File != nil))
                        Spacer()
                        // How the sound is shown: the flat waveform, the Frequency Circle, or one of the 3D views.
                        Picker("View", selection: $Style)
                        {
                            ForEach(WaveformStyle.allCases)
                            {
                                Text($0.Title)
                            }
                        }
                        .labelsHidden()
                        .fixedSize()
                        .help(Hint.View)
                        // Clear goes back to no file, and the default size.
                        Button("Clear", systemImage: "xmark.circle")
                        {
                            Playback.Clear()
                            RestoreDefaultSize()
                        }
                        .labelStyle(.iconOnly)
                        .disabled(Playback.File == nil)
                        .help(Hint.Clear(HasFile: Playback.File != nil))
                    }
                    // The waveform takes all the space between the file name and the scale, and scales itself to fit it. Shown as
                    // the style in the menu says.
                    WaveformDisplay(Playback: Playback, Style: Style, ViewResets: ViewResets)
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
                        // A click moves the playhead to where it is; a double click puts the window back to its default
                        // size. Gestures rather than a Button, because the place clicked and the number of clicks matter. The double
                        // click comes first, so its first click does not also move the playhead.
                        .gesture(TapGesture(count: 2).exclusively(before: SpatialTapGesture()).onEnded
                        {
                            Tap in
                            switch Tap
                            {
                                case .first:
                                    RestoreDefaultSize()

                                case .second(let Click):
                                    // On the flat waveform and the Frequency Circle, a click means a place in the sound. In a 3D
                                    // view it does not (a drag there turns the view).
                                    if let Progress = Style.Progress(AtClick: Click.location, In: WaveformSize)
                                    {
                                        Playback.Seek(To: Progress)
                                    }
                            }
                        })
                        .help(Hint.Display(HasFile: Playback.File != nil, Style: Style))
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
            // Starts at the default size, and follows the window as the user resizes it, down to MinimumSize.
            .frame(minWidth: Self.MinimumSize.width, idealWidth: DefaultSize.width, maxWidth: .infinity,
                   minHeight: Self.MinimumSize.height, idealHeight: DefaultSize.height, maxHeight: .infinity)
            // The scales follow the window as it is stretched or compressed: 1 at the default size, 2 at twice it, and so on.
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
                ApplyScale(For: NewSize)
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
            BottomBar(Playback: Playback, CanResetView: Style.IsThreeD, CanSetDefaultSize: AreaSize != DefaultSize,
                      OnResetView: {ViewResets += 1}, OnSetDefaultSize: SetDefaultSize)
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

    /// Sets the scales, and with them the duration and pitch, for a size of the waveform area.
    private func ApplyScale(For Size: CGSize)
    {
        let Scale = WindowScale(Size: Size, Starting: DefaultSize)
        HorizontalScale = Scale.Horizontal
        // The music is stretched in time as the window is stretched across: wider plays slower, narrower faster, at the same
        // pitch.
        Playback.SetStretch(Scale.Horizontal)
        // And its pitch follows the window's height: taller is higher, shorter lower, at the same speed.
        Playback.SetPitch(Scale.Vertical)
        VerticalScale = Scale.Vertical
    }

    /// Makes the window's size now the default one, here and at later launches, so both scales read 1 and the sound plays at its normal speed and pitch. The
    /// window itself does not change.
    private func SetDefaultSize()
    {
        guard AreaSize.width > 0, AreaSize.height > 0 else
        {
            return
        }
        DefaultSize = AreaSize
        Self.SizeStore.Save(AreaSize)
        ApplyScale(For: AreaSize)
    }

    /// Puts the window back to its default size (the waveform area at `DefaultSize`), animated. Used by a double click on the
    /// waveform and by Clear.
    private func RestoreDefaultSize()
    {
        if let HostWindow
        {
            WindowSizer.Resize(HostWindow, PartSize: AreaSize, To: DefaultSize, Animate: true)
        }
    }

    /// Gives the window its default size, once, as soon as both the window and the waveform area's size are known. The system may
    /// open the window at a size remembered from an earlier launch; this puts it back to the waveform area's default size, with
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
        WindowSizer.Resize(HostWindow, PartSize: AreaSize, To: DefaultSize, Animate: false)
    }

    /// The size of the waveform area (the window less the bottom bar) when the window first opens, before any other default is saved.
    static let StartingSize = CGSize(width: 512, height: 256)

    /// The smallest the waveform area can be made, so the labels and waveform still fit.
    static let MinimumSize = CGSize(width: 256, height: 128)

    /// Where the default size is remembered between launches.
    private static var SizeStore: DefaultSizeStore
    {
        DefaultSizeStore(Starting: StartingSize, Minimum: MinimumSize)
    }
}

#Preview
{
    ContentView()
}
