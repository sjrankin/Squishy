//
//  WindowReader.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AppKit
import SwiftUI

/// An invisible view that reports the window it is placed in, so SwiftUI code can resize that window. Put it in a `background`.
struct WindowReader: NSViewRepresentable
{
    /// Called with the window once the view is in one.
    let OnWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> WindowReportingView
    {
        WindowReportingView(OnWindow: OnWindow)
    }

    func updateNSView(_ View: WindowReportingView, context: Context)
    {
    }
}
