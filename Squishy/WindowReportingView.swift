//
//  WindowReportingView.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AppKit

/// The AppKit view behind `WindowReader`: it calls `OnWindow` when it is put in a window.
final class WindowReportingView: NSView
{
    private let OnWindow: (NSWindow) -> Void

    init(OnWindow: @escaping (NSWindow) -> Void)
    {
        self.OnWindow = OnWindow
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder)
    {
        fatalError("WindowReportingView is not made from a nib.")
    }

    override func viewDidMoveToWindow()
    {
        super.viewDidMoveToWindow()
        if let window
        {
            OnWindow(window)
        }
    }
}
