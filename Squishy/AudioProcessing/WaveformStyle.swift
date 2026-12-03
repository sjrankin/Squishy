//
//  WaveformStyle.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics

/// How the sound is shown in the main area of the window.
nonisolated enum WaveformStyle: String, CaseIterable, Identifiable, Sendable
{
    /// The flat waveform the program started with.
    case Flat
    /// A flat ring: time around it, pitch outward, and color for how loud.
    case Circle
    /// The waveform as a solid ribbon with depth, that can be turned around.
    case Ribbon
    /// How loud each pitch is, over time, as a landscape that can be turned around.
    case Surface
    /// The Frequency Circle as a landscape that can be turned around.
    case Disc
    /// How loud each pitch is, over time, wrapped around a globe.
    case Sphere

    var id: Self
    {
        self
    }

    /// The name shown in the menu.
    var Title: String
    {
        switch self
        {
            case .Flat:
                "2D Waveform"
            case .Circle:
                "2D Frequency Circle"
            case .Ribbon:
                "Extruded Waveform Ribbon"
            case .Surface:
                "Frequency Surface"
            case .Disc:
                "3D Frequency Circle"
            case .Sphere:
                "3D Frequency Sphere"
        }
    }

    /// True for the styles drawn in three dimensions.
    var IsThreeD: Bool
    {
        self != .Flat && self != .Circle
    }

    /// True for the styles that show the sound's frequencies, and so need its spectrogram.
    var UsesSpectrogram: Bool
    {
        self != .Flat && self != .Ribbon
    }

    /// True for the round 3D shapes, which are not stretched to the window's shape.
    var KeepsProportions: Bool
    {
        self == .Disc || self == .Sphere
    }

    /// The place in the sound that a click on the display stands for.
    /// - Parameter Click: Where, in the display's coordinates.
    /// - Parameter Size: The display's size.
    /// - Returns: 0 to 1, or `nil` if the click does not mean a place: off the Frequency Circle's ring, or anywhere in a 3D view
    ///   (where a place on the screen is not one place in the sound).
    func Progress(AtClick Click: CGPoint, In Size: CGSize) -> Double?
    {
        switch self
        {
            case .Flat:
                // Inset by half the waveform's 2-point line, as the playhead is.
                PlayheadShape.Progress(AtX: Click.x, In: CGRect(origin: .zero, size: Size), Inset: 1)
            case .Circle:
                CircleGeometry(Size: Size).Progress(At: Click)
            case .Ribbon, .Surface, .Disc, .Sphere:
                nil
        }
    }
}
