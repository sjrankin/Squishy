//
//  SceneCanvas.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// Draws a 3D shape, made of faces, as seen by a camera: the furthest faces first, so nearer ones cover them.
struct SceneCanvas: View
{
    let Faces: [Face]
    let Camera: SceneCamera
    let Style: WaveformStyle

    var body: some View
    {
        Canvas
        {
            Context, Size in
            let Framing = SceneFraming(Camera: Camera, Style: Style, Size: Size)
            Self.Draw(Framing.Sorted(Faces), Style: Style, In: &Context)
        }
    }

    /// Fills the faces, in the order given.
    static func Draw(_ Faces: [SceneCamera.ProjectedFace], Style: WaveformStyle, In Context: inout GraphicsContext)
    {
        for Projected in Faces
        {
            let Edge = Outline(Projected.Points)
            let Fill = FillColor(Projected, Style: Style)
            Context.fill(Edge, with: .color(Fill))
            // The ribbon's blocks are told apart by a thin dark edge. The landscape's cells are drawn again in their own color,
            // which closes the hairline gaps that show between neighboring cells.
            Context.stroke(Edge, with: .color(Style == .Ribbon ? .black.opacity(0.3) : Fill), lineWidth: 0.5)
        }
    }

    /// A closed path through the points.
    static func Outline(_ Points: [CGPoint]) -> Path
    {
        var Outline = Path()
        Outline.addLines(Points)
        Outline.closeSubpath()
        return Outline
    }

    /// The color of a face: the waveform's red, lit; or, for the landscape, blue for quiet through to red for loud.
    static func FillColor(_ Face: SceneCamera.ProjectedFace, Style: WaveformStyle) -> Color
    {
        switch Style
        {
            case .Surface, .Disc, .Sphere:
                LoudnessColor.For(Face.Value, Brightness: min(1, 0.35 + 0.65 * Face.Shade))

            case .Ribbon, .Flat, .Circle:
                Color(red: 0.9 * Face.Shade, green: 0.3 * Face.Shade, blue: 0.26 * Face.Shade)
        }
    }
}
