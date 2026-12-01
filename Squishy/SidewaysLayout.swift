//
//  SidewaysLayout.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import SwiftUI

/// Holds one view that is turned a quarter turn (with `rotationEffect`) and takes up the room it needs turned: as wide as the view
/// is tall, and as tall as it is wide. `rotationEffect` alone only changes how a view is drawn, not the room the layout gives it, so
/// a turned label would keep its unturned width and overlap the views beside it.
struct SidewaysLayout: Layout
{
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize
    {
        guard let Content = subviews.first else
        {
            return .zero
        }
        let Upright = Content.sizeThatFits(.unspecified)
        return CGSize(width: Upright.height, height: Upright.width)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ())
    {
        // Laid out upright at its own size around the middle; its rotation (about its center) then turns it to fit the bounds.
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified)
    }
}
