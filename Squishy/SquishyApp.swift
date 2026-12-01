//
//  SquishyApp.swift
//  Squishy
//
//  Created by Stuart Rankin on 12/1/26.
//

import SwiftUI

@main
struct SquishyApp: App
{
    var body: some Scene
    {
        // A single Window (not a WindowGroup): when it is the app's only scene, closing it quits the app. It also means there is
        // only ever one main window, so File > New Window is not offered.
        Window("Squishy", id: "Main")
        {
            ContentView()
        }
        // With no default size given, the window opens at ContentView's ideal size: the waveform area's starting size plus the
        // bottom bar, whatever height the bar turns out to be. Not the default (much larger) window size or a size remembered from
        // an earlier launch. It can then be resized freely, down to ContentView's minimum size.
        .windowResizability(.contentMinSize)
        .restorationBehavior(.disabled)
    }
}
