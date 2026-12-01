//
//  WindowSizerTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import CoreGraphics
@testable import Squishy
import Testing

struct WindowSizerTests
{
    @Test func TheWindowChangesByWhatThePartIsOff()
    {
        // The window is 600 x 400, with 500 x 225 of it the waveform area (the rest is the title bar, bottom bar and so on). To make
        // the area 512 x 256, the window grows by 12 x 31, and those other parts keep their sizes.
        let Frame = CGRect(x: 50, y: 100, width: 600, height: 400)
        let Resized = WindowSizer.Resized(Frame, PartSize: CGSize(width: 500, height: 225), Target: CGSize(width: 512, height: 256))
        #expect(Resized.size == CGSize(width: 612, height: 431))
    }

    @Test func ResizingKeepsTheTopLeftCorner()
    {
        // AppKit's y goes up: the top is 100 + 400 = 500, and stays there.
        let Frame = CGRect(x: 50, y: 100, width: 600, height: 400)
        let Resized = WindowSizer.Resized(Frame, PartSize: CGSize(width: 900, height: 300), Target: CGSize(width: 512, height: 256))
        #expect(Resized == CGRect(x: 50, y: 144, width: 212, height: 356))
        #expect(Resized.maxY == Frame.maxY)
        #expect(Resized.minX == Frame.minX)
    }

    @Test func APartAlreadyTheRightSizeLeavesTheWindowAlone()
    {
        let Frame = CGRect(x: 10, y: 20, width: 600, height: 400)
        #expect(WindowSizer.Resized(Frame, PartSize: CGSize(width: 512, height: 256), Target: CGSize(width: 512, height: 256)) == Frame)
    }
}
