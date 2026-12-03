//
//  CameraTransitionTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

@testable import Squishy
import Testing

struct CameraTransitionTests
{
    private let Home = SceneCamera.Surface
    private let Away = SceneCamera(Yaw: 1.2, Pitch: 1.3, Zoom: 2.5)

    @Test func TheMoveTakesOneSecond()
    {
        #expect(CameraTransition.Seconds == 1)
    }

    @Test func ItStartsWhereTheViewWasAndEndsAtHome()
    {
        let Move = CameraTransition(From: Away, To: Home)
        let First = Move.Camera(After: 0)
        #expect(abs(First.Yaw - Away.Yaw) < 1e-9)
        #expect(abs(First.Pitch - Away.Pitch) < 1e-9)
        #expect(abs(First.Zoom - Away.Zoom) < 1e-9)
        #expect(Move.Camera(After: 1) == Home)
        #expect(Move.Camera(After: 5) == Home)
        #expect(Move.Camera(After: -1) == First)
    }

    @Test func ItIsSteadyAndGentleAtBothEnds()
    {
        let Move = CameraTransition(From: Away, To: Home)
        let Pitches = (0 ... 20).map{Move.Camera(After: Double($0) / 20).Pitch}
        let Steps = zip(Pitches, Pitches.dropFirst()).map{$0 - $1}
        // Always toward home, never past it.
        #expect(Steps.allSatisfy{$0 > 0})
        #expect(Steps[0] < Steps[10])
        #expect(Steps[19] < Steps[10])
    }

    @Test func ItTurnsTheShortWayAfterSeveralTurns()
    {
        let Wound = SceneCamera(Yaw: Home.Yaw + 6 * .pi + 0.5, Pitch: Home.Pitch)
        let Move = CameraTransition(From: Wound, To: Home)
        for Step in 0 ... 10
        {
            #expect(abs(Move.Camera(After: Double(Step) / 10).Yaw - Home.Yaw) <= 0.5 + 1e-9)
        }
        // The start looks the same as the wound view: it differs by whole turns only.
        #expect(abs((Move.Camera(After: 0).Yaw - Wound.Yaw).remainder(dividingBy: 2 * .pi)) < 1e-9)
    }
}
