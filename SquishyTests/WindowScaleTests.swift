//
//  WindowScaleTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import CoreGraphics
@testable import Squishy
import Testing

struct WindowScaleTests
{
    private let Starting = CGSize(width: 512, height: 128)

    @Test func TheStartingSizeIsOne()
    {
        #expect(WindowScale(Size: Starting, Starting: Starting) == WindowScale(Size: CGSize(width: 1, height: 1),
                                                                                Starting: CGSize(width: 1, height: 1)))
        let Scale = WindowScale(Size: Starting, Starting: Starting)
        #expect(Scale.Horizontal == 1 && Scale.Vertical == 1)
    }

    @Test func StretchingAndCompressingChangeEachSideOnItsOwn()
    {
        let Wider = WindowScale(Size: CGSize(width: 1024, height: 128), Starting: Starting)
        #expect(Wider.Horizontal == 2 && Wider.Vertical == 1)
        let Shorter = WindowScale(Size: CGSize(width: 512, height: 96), Starting: Starting)
        #expect(Shorter.Horizontal == 1 && Shorter.Vertical == 0.75)
    }

    @Test func NoStartingSizeIsOne()
    {
        let Scale = WindowScale(Size: CGSize(width: 300, height: 300), Starting: .zero)
        #expect(Scale.Horizontal == 1 && Scale.Vertical == 1)
    }
}
