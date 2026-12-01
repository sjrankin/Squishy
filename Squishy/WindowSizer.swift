//
//  WindowSizer.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AppKit

/// Changes the size of a window so one part of its content becomes a given size. SwiftUI has no way to resize a window once it is
/// open, so this uses the window itself.
///
/// The window is resized by the difference between the part's size now and the size wanted, rather than set to a size worked out
/// from its parts: SwiftUI content reaches up under the title bar, and other parts (such as a bottom bar) add their own height, so
/// the difference is the one thing that is certain.
enum WindowSizer
{
    /// Resizes a window so that a part of its content becomes a given size, keeping the window's top left corner where it is, as a
    /// window does when the user drags its bottom right corner.
    /// - Parameter Window: The window.
    /// - Parameter PartSize: The part's size now, as measured.
    /// - Parameter Target: The size the part should be.
    /// - Parameter Animate: True to animate the change.
    static func Resize(_ Window: NSWindow, PartSize: CGSize, To Target: CGSize, Animate: Bool)
    {
        let Frame = Resized(Window.frame, PartSize: PartSize, Target: Target)
        guard Frame != Window.frame else
        {
            return
        }
        Window.setFrame(Frame, display: true, animate: Animate)
    }

    /// A window frame grown or shrunk by the difference between a part's size and the size wanted, with its top left corner kept in
    /// place.
    /// - Parameter Frame: The frame now, in screen coordinates (AppKit's: y goes up, so the top is `maxY`).
    /// - Parameter PartSize: The part's size now.
    /// - Parameter Target: The size the part should be.
    nonisolated static func Resized(_ Frame: CGRect, PartSize: CGSize, Target: CGSize) -> CGRect
    {
        let Size = CGSize(width: Frame.width + Target.width - PartSize.width, height: Frame.height + Target.height - PartSize.height)
        return CGRect(x: Frame.minX, y: Frame.maxY - Size.height, width: Size.width, height: Size.height)
    }
}
