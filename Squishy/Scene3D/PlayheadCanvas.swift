//
//  PlayheadCanvas.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// The playhead of a 3D view, drawn over the shape: a translucent sheet standing across it at a place in the sound. The parts of the
/// shape in front of the sheet are drawn again over it, so it stands inside the shape.
struct PlayheadCanvas: View
{
    let Faces: [Face]
    let Camera: SceneCamera
    let Style: WaveformStyle
    /// Where the sheet stands, 0 (the start of the sound) to 1 (the end). A property, so a change to it draws the sheet again.
    let Progress: Double

    /// The width of the sheet's edge.
    private static let EdgeWidth = 2.0

    var body: some View
    {
        Canvas
        {
            Context, Size in
            let Framing = SceneFraming(Camera: Camera, Style: Style, Size: Size)
            let Standing = PlayheadSheet.For(Style, Progress: Progress)
            let Sheet = SceneCanvas.Outline(Standing.Corners.map{Framing.Project($0).Point})
            Context.fill(Sheet, with: .color(.accentColor.opacity(0.3)))
            Context.stroke(Sheet, with: .color(.accentColor), lineWidth: Self.EdgeWidth)
            // Only what covers the sheet on the screen needs drawing again.
            let Covered = Sheet.boundingRect.insetBy(dx: -Self.EdgeWidth, dy: -Self.EdgeWidth)
            let Front = Framing.Sorted(PlayheadOcclusion.InFront(Faces, Of: Standing, Viewer: Camera.Position))
                .filter{SceneCanvas.Outline($0.Points).boundingRect.intersects(Covered)}
            Context.drawLayer
            {
                Layer in
                // Kept to the sheet and its edge: elsewhere the shape is already drawn as it should be.
                Layer.clip(to: Sheet.union(Sheet.strokedPath(StrokeStyle(lineWidth: Self.EdgeWidth))))
                SceneCanvas.Draw(Front, Style: Style, In: &Layer)
            }
        }
    }
}
