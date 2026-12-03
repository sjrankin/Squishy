//
//  Waveform3D.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// The sound as a 3D shape that can be turned around: the Extruded Waveform Ribbon, the Frequency Surface, the 3D Frequency Circle,
/// or the Frequency Sphere. Drag to turn it, and
/// pinch to zoom. The camera starts afresh when the style changes (the view is made again then).
struct Waveform3D: View
{
    let Playback: AudioPlayback
    let Style: WaveformStyle
    /// Goes up each time the view is to go back to its starting angle and zoom.
    let ViewResets: Int

    @State private var Camera: SceneCamera
    /// The camera as it was when the current drag or pinch began, so the whole gesture is measured from there.
    @State private var GestureStart: SceneCamera? = nil
    /// The move back to the starting view, while it is under way.
    @State private var Transition: CameraTransition? = nil
    /// The shape, rebuilt when the sound (or its spectrogram) changes, not on every move of the camera.
    @State private var Faces: [Face] = []
    /// A coarser shape drawn while the view is moving (being turned, zoomed, or reset), so that the movement stays smooth.
    @State private var TurningFaces: [Face] = []

    init(Playback: AudioPlayback, Style: WaveformStyle, ViewResets: Int = 0)
    {
        self.Playback = Playback
        self.Style = Style
        self.ViewResets = ViewResets
        _Camera = State(initialValue: .Starting(For: Style))
    }

    var body: some View
    {
        ZStack
        {
            if Faces.isEmpty
            {
                Text(Playback.File == nil ? "Drop an audio file to see it in 3D." : "")
                    .foregroundStyle(.secondary)
            }
            else
            {
                // In full detail when still; coarser while moving.
                let Shown = GestureStart == nil && Transition == nil ? Faces : TurningFaces
                SceneCanvas(Faces: Shown, Camera: Camera, Style: Style)
                Playhead3D(Playback: Playback, Faces: Shown, Camera: Camera, Style: Style)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .gesture(DragGesture(minimumDistance: 3)
            .onChanged
            {
                Drag in
                // Taking hold of the view stops a reset part way, and carries on from there.
                Transition = nil
                let Start = GestureStart ?? Camera
                GestureStart = Start
                Camera = Start.Orbited(DeltaX: Drag.translation.width, DeltaY: Drag.translation.height)
            }
            .onEnded
            {
                _ in
                GestureStart = nil
            })
        .simultaneousGesture(MagnifyGesture()
            .onChanged
            {
                Pinch in
                Transition = nil
                let Start = GestureStart ?? Camera
                GestureStart = Start
                Camera = Start.Zoomed(By: Pinch.magnification)
            }
            .onEnded
            {
                _ in
                GestureStart = nil
            })
        // The frequencies take a moment to work out; the ribbon needs nothing more than the waveform.
        .overlay
        {
            if Style.UsesSpectrogram, Playback.IsAnalyzing
            {
                ProgressView("Analyzing frequencies…")
                    .padding()
                    .background(.regularMaterial, in: .rect(cornerRadius: 8))
            }
        }
        .onChange(of: Playback.Samples, initial: true)
        {
            Rebuild()
        }
        .onChange(of: Playback.Spectrogram, initial: true)
        {
            Rebuild()
        }
        // Back to the starting angle and zoom, smoothly. Only the view changes: the window, and so the pitch and duration, stay as
        // they are.
        .onChange(of: ViewResets)
        {
            GestureStart = nil
            let Home = SceneCamera.Starting(For: Style)
            Transition = Camera == Home ? nil : CameraTransition(From: Camera, To: Home)
        }
        .task(id: Transition)
        {
            await Run(Transition)
        }
        // Asks for the spectrogram when a frequency view needs one: on first showing, and again whenever the sound changes
        // (a new file, or a rolling mean applied or reset).
        .task(id: Playback.NeedsSpectrogram)
        {
            if Style.UsesSpectrogram, Playback.NeedsSpectrogram
            {
                Playback.AnalyzeSpectrogram()
            }
        }
    }

    /// Moves the camera along a transition, a step for each frame, until it arrives or something else takes over.
    private func Run(_ Moving: CameraTransition?) async
    {
        guard let Moving else
        {
            return
        }
        // Timed by the clock, not by counting steps, so the move takes as long however quickly the frames are drawn.
        while !Task.isCancelled, Transition == Moving
        {
            let Elapsed = (ContinuousClock.now - Moving.Began) / .seconds(1)
            Camera = Moving.Camera(After: Elapsed)
            if Elapsed >= CameraTransition.Seconds
            {
                Transition = nil
                return
            }
            try? await Task.sleep(for: .seconds(1.0 / 60))
        }
    }

    /// Makes the shape again from the sound.
    private func Rebuild()
    {
        switch Style
        {
            case .Ribbon:
                Faces = RibbonGeometry.Faces(Samples: Playback.Samples ?? [])
                // The ribbon has few enough faces to be turned as it is.
                TurningFaces = Faces

            case .Surface:
                Build(SurfaceGeometry.Faces)

            case .Disc:
                Build(DiscGeometry.Faces)

            case .Sphere:
                Build(SphereGeometry.Faces)

            case .Flat, .Circle:
                Faces = []
                TurningFaces = []
        }
    }

    /// Makes a shape from the spectrogram, in full detail and the coarser one for while it is moving.
    private func Build(_ Shape: (Spectrogram) -> [Face])
    {
        let Grid = Playback.Spectrogram ?? .Empty
        Faces = Shape(Grid)
        TurningFaces = Shape(Grid.Reduced(Columns: SurfaceGeometry.TurningColumns, Rows: SurfaceGeometry.TurningRows))
    }
}
