# Squishy

Stuart Rankin\
December 2026

## Summary
I was given the idea for this program by a friend (thank you, Alan!). Essentially, the program works by loading a sound file (that is supported by `AVFoundation`) and displaying a waveform that represents the sounds in the file.

By stretching the window horizontally, the duration of the sounds is increased. Shortening the length decreases the duration. Making the window taller increases the pitch and shortening the window decreases the pitch.

## Download
A ready-to-run copy of Squishy for the Mac is on the [Releases page](https://github.com/sjrankin/Squishy/releases/latest). Download the `Squishy-*.zip` file from the latest release, unzip it, and drag `Squishy.app` into your Applications folder. The app is signed and notarized by Apple, so it opens like any other Mac app.

The current version is [Squishy 1.1](https://github.com/sjrankin/Squishy/releases/tag/v1.1) ([direct download of `Squishy-1.1.zip`](https://github.com/sjrankin/Squishy/releases/download/v1.1/Squishy-1.1.zip)). Earlier versions, such as [Squishy 1.0](https://github.com/sjrankin/Squishy/releases/tag/v1.0), are on the Releases page.

**Squishy needs macOS 27 or later.**

PRs are accepted. Please let me know of bugs that need to be fixed.

## Rationale
This program was written out of a sense of curiosity and a desire to amuse a friend. A more production-worthy program would not use the window size for adjustments (simple sliders would suffice). However, the stretching/contracting of the user interface to control the sound satisfies my sense of whimsy.

## Test Data
I used an `.oga` file from Wikimedia Commons that is in public domain: https://commons.wikimedia.org/wiki/File:Rimsky-Korsakov_-_flight_of_the_bumblebee.oga. This file was created by a US government employee in the course of his duties, and by US law, is in public domain.

This file cannot be uploaded to GitHub because it is not a supported type.

## Running
When Squishy first loads, the user will see the start up view with a sine wave flowing through. The sine wave is only an affection and has no functionality.

https://github.com/user-attachments/assets/56d8d89a-9f43-4b16-9547-11c05b9cc4b6

The user loads a sound file by dragging and dropping it onto Squishy's window.

Pressing the Play button will play the sound, and the Pause button pauses. The Repeat button (the two arrows in a loop) stays pressed while it is on, and makes the sound start again from the beginning each time it reaches the end, until you press Pause. The Clear button (the X, at the right of the top line) stops the playing, removes the sound file from the program, and redisplays the sine wave. (The separate Reset button, the circular arrow, only undoes the rolling mean; see [Rolling Mean](#rolling-mean) below.)

### User Interface

<img src="Images/SquishyInterface2.png" alt="Image of Squishy to point out the features of the user interface." width="500">

Squishy's interface is straightforward. The top line shows the name of the file being processed (or if no file is loaded, instructions on dropping a file). The primary display is the waveform of the file (or moving sine waves if no file loaded). 

When the file is playing, the user can tap on a location and the playback will move to that position.

The column to the left (which shows `1.00` in the example above) is the current mutliplier for the pitch. Reducing the height of the window reduces the pitch. Increasing the height of the window increases the pitch. The number will change to reflect the pitch.

Under the waveform, is a number (`1.00` in the example above) which is the current multipier for the duration of the sound. Increasing the width of the window increases the duration of the sound, and decreasing the width of the window decreases the duration of the sound. The value of the number will change to reflect the width.

Double clicking the waveform returns the window to its default size (`1.00` for the height and `1.00` for the width). The default size is 512 × 256 for the waveform area, until you choose another with the Set Default Size button; Squishy remembers your choice.

The picture was taken before several of the controls below were added.

### Controls

Rest the pointer on any of these for a moment to see a hint. A control that is greyed out says what it needs.

**Top line**

| Control | What it does |
| --- | --- |
| File name | The loaded file, or instructions to drop one. |
| View menu | Chooses **2D Waveform**, **2D Frequency Circle**, **Extruded Waveform Ribbon**, **Frequency Surface**, **3D Frequency Circle**, or **3D Frequency Sphere** (see [Views](#views)). |
| Clear (the X in a circle) | Stops playing, removes the file and any rolling mean, brings back the sine wave, and returns the window to its default size. Available when a file is loaded. |

**Around the waveform**

| Control | What it does |
| --- | --- |
| Number at the left | The pitch multiplier, set by the window's height. |
| Number underneath | The duration multiplier, set by the window's width. |
| Click on the 2D waveform | Moves the playhead there. |
| Click on the Frequency Circle's ring | Moves the playhead to the time in that direction from the middle. |
| Double click | Returns the window to its default size. |
| Drag, in a 3D view | Turns the view. |
| Pinch, in a 3D view | Zooms. |
| Drop a file | Loads it, replacing any file already loaded. |

**Bottom bar**

| Control | What it does |
| --- | --- |
| Play | Plays the file. |
| Pause | Pauses it. |
| Repeat (two arrows in a loop) | Stays pressed while on, and starts the sound again each time it reaches the end, until you press Pause. |
| Size box | The number of samples for the rolling mean. |
| Rolling | Applies the rolling mean (see [Rolling Mean](#rolling-mean)). |
| Reset (the circular arrow) | Undoes the rolling mean only, and empties the Size box. |
| Reset View (the 3D rotation symbol) | In a 3D view, moves the view smoothly, over one second, back to its starting angle and zoom. The pitch and duration do not change. |
| Set Default Size (the nested rectangles, next to Reset View) | Makes the window's current size the default. The window does not move or resize; both numbers go back to `1.00`, so the sound plays at its normal pitch and speed. Later stretching is measured from this size, and a double click or Clear returns to it. Available when the window is not already at the default size. Squishy remembers it, and opens at that size next time. To choose another, resize the window and press the button again. |
| Time, at the right | Elapsed time and total time at the current width. In a narrow window they are shown one above the other. |

### Views
The menu on the top line (to the right of the file name) chooses how the sound is shown. It starts on **2D Waveform**.

- **2D Waveform:** The flat waveform described above.
- **2D Frequency Circle:** The sound's pitches drawn as a ring, explained in [Reading the Frequency Circle](#reading-the-frequency-circle).
- **Extruded Waveform Ribbon:** The same waveform made solid, as a row of blocks with depth. Each block runs from the quietest to the loudest point of its stretch of the sound. A translucent sheet standing across and through the ribbon is the playhead, and it moves as the sound plays; the parts of the ribbon in front of it hide it.
- **Frequency Surface:** A 3D landscape of the sound's pitches, explained in [Reading the Frequency Surface](#reading-the-frequency-surface). A translucent sheet standing across and through the landscape is the playhead.
- **3D Frequency Circle:** The Frequency Circle lying flat as a landscape, explained in [Reading the 3D Frequency Circle and Sphere](#reading-the-3d-frequency-circle-and-sphere).
- **3D Frequency Sphere:** The sound wrapped around a globe, explained in the same section.

In the four 3D views:
- The ribbon and the Frequency Surface fill the space and stretch with the window, across and down, as the 2D waveform does. The 3D circle and the sphere keep their shape, as large as the space allows.
- **Drag** to turn the view around, and **pinch** to zoom. Choosing a view again starts it from its own starting angle.
- The **Reset View** button (the 3D rotation symbol, in its own section of the bottom row) glides the view back to its starting angle and zoom over one second, taking the short way round. Dragging or pinching during the move takes over from wherever it has got to. It leaves the window alone, so the pitch and duration do not change.
- The three frequency landscapes (the surface, the 3D circle, and the sphere) are drawn a little coarser while they are moving (being turned, zoomed, or reset), so that they keep up, and in full detail when still.
- The playhead, the Play, Pause, and Repeat buttons, the rolling mean, and the stretching and pitch of the window all work as in the 2D views. The rolling mean shows in the Frequency Surface as the loss of the high pitches.
- Clicking does not move the playhead, because a place on the screen no longer means a single place in the sound. Switch to one of the 2D views to click to a place. A double click still returns the window to its default size.
- The speed and pitch multipliers on the edges of the window still follow the window's size in every view.

### Reading the Frequency Circle
The Frequency Circle holds the same information as the Frequency Surface, drawn flat as a ring.

| Direction | Meaning |
| --- | --- |
| Around, clockwise from the top | Time. The start of the file is at 12 o'clock, a quarter of the way through is at 3 o'clock, and the end comes back round to the top. |
| Outward from the middle | Pitch, from low (about 60 Hz) at the edge of the hole to high (about 16 kHz) at the rim. |
| Color | Loudness of that pitch at that time, from blue (quiet) through green and yellow to red (loud). |

- The **playhead** is the black line, edged in white, across the ring. It goes round as the sound plays.
- **Click** anywhere on the ring to move the playhead to that time. It works while playing or paused. Only the direction from the middle matters, not how far out you click. Clicks in the hole or well outside the circle do nothing.
- A **ring-shaped band** is a pitch that is held. A **spoke** from the middle outward is a short sound with many pitches, such as a drum hit. A **blue wedge** is silence.
- The circle stays round, as large as the shorter side of its space allows. Stretching the window still changes the speed and pitch.
- A double click returns the window to its default size, and the rolling mean shows as the outer part of the ring turning blue.
- The scales and limits described in [Reading the Frequency Surface](#reading-the-frequency-surface) apply here too.

### Reading the Frequency Surface
The waveform shows how strong the sound is from moment to moment. The Frequency Surface shows *which pitches* make up the sound at each moment: it is a spectrogram drawn as a landscape.

| Direction | Meaning |
| --- | --- |
| Left to right | Time, from the start of the file to its end. |
| Front to back | Pitch, from low (about 60 Hz, a deep bass note) to high (about 16 kHz, a thin hiss). |
| Height and color | Loudness of that pitch at that time. Low and blue is quiet; through green and yellow to high and red is loud. |

What you can see in it:
- A **ridge running left to right** is a pitch that is held, such as a sustained note or a hum.
- A **ridge that wanders toward the back or front** is a pitch rising or falling, such as a melody or a siren.
- A **wall running front to back** is a short sound containing many pitches at once, such as a drum hit or a click.
- **Several parallel ridges** are usually one note and its overtones, which give an instrument or voice its particular character.
- **Flat blue ground** is silence, or pitches that are not present.

How to interpret it:
- Pitch is spaced as the ear hears it (and as keys are on a piano): equal distances are equal musical intervals. The depth covers about eight octaves, in 48 bands of about two semitones each.
- Loudness is measured in decibels and compared with the **loudest point of the same file**. The top is that point, and anything 70 dB or more below it is flat. So heights compare moments and pitches within one file, not the volume of one file with another.
- The surface has 128 slices across the file, each looking at 2,048 samples (about 1/20 of a second at 44.1 kHz). In a long file the slices are well apart, so a very brief sound between two of them may not appear.
- The lowest bands are narrower than the analysis can separate, so neighboring ridges at the very front may look alike.
- Stereo files are mixed to one channel first. A file with a lower sample rate cannot hold the highest pitches, so the back edge is then half its sample rate.
- It shows the sound as stored (with any rolling mean applied). Stretching the window changes how the file is *played*, not the shape of the surface. A rolling mean flattens the back of the landscape, because it removes high pitches.
- The pitches are worked out when you first choose this view (a moment for a long file), and again whenever the sound changes.

### Reading the 3D Frequency Circle and Sphere
Both show the same pitches and loudness as the [Frequency Surface](#reading-the-frequency-surface), with the same colors (blue is quiet, red is loud), bent into round shapes.

| | 3D Frequency Circle | 3D Frequency Sphere |
| --- | --- | --- |
| Time | Around the ring, clockwise seen from above, starting at the back. | Around the globe like longitude, starting at the front and moving to the right. |
| Pitch | Outward: low at the edge of the hole, high at the rim. | Upward like latitude: low near the bottom, high near the top. |
| Loudness | Height above the ring, and color. | How far the surface stands out from the middle, and color. |
| Playhead | A translucent sheet standing from the hole past the rim. | A translucent half circle from pole to pole; mostly its edge shows, standing just outside the surface. |

- The end of the sound comes round to meet the start, so there may be a step where they join.
- The small area at each pole of the sphere is closed with a flat cap.
- On the sphere half of the sound is on the far side. Drag to turn it round and follow the playhead.
- Drag, pinch, Reset View, the rolling mean, and the playback controls work as in the other 3D views. As in them, clicking does not move the playhead; use a 2D view for that.

### Examples
Examples of each frequency/pitch display follow.
#### 2D Waveform
This is a standard-looking 2D waveform for the audio track.

<img src="Images/2DWaveform.png" alt="Image of 2D waveform." width="300">

#### Extruded 2D Waveform
This is the 2D waveform extruded into a 3D shape.

<img src="Images/ExtrudedWaveform.png" alt="Image of 2D waveform extruded into 3D." width="300">

#### 3D Frequency Surface
This is a 3D surface of frequencies over time.

<img src="Images/FrequencySurface.png" alt="3D frequency surface over time." width="300">

#### Circular 3D Frequency Surface
This is the 3D frequency Surface mapped to a circle with the 3D aspects left in place.

<img src="Images/3DFrequencyCircle.png" alt="Image of a 3D frequency surface mapped to a circle." width="300">

#### Spherical 3D Frequency Surface
This ia the 3D frequency surface mapped to the surface of a sphere.

<img src="Images/3DFrequencySphere.png" alt="Image of 3D frequency surface mapped to a sphere." width="300">

#### 2D Frequency Circle
This is just the 3D frequency surface mapped to 2D then wrapped into 360° and projected onto a circle.

<img src="Images/2DFrequencyCircle.png" alt="Image of 2D frequency circle." width="300">

### Rolling Mean
The rolling mean smooths the sound. Each sample is replaced by the average of itself and the samples before it, starting at the beginning of the file and going to the end. The waveform shows the smoothed result and Squishy plays it, in the same way as the original sound. Stretching the window to change the speed and pitch still works.

- **Size box:** Type the sample size, the number of samples to average, as a whole number of 1 or more. A small number (such as `8`) takes off a little of the harshest high frequencies; a large one (such as `500`) removes most of them and makes the sound duller. The box and the Rolling button are only available once a file's waveform has been drawn.
- **Rolling button:** Applies the rolling mean with the size in the box. Pressing Return in the box does the same. If the sound is playing, it carries on from the same place with the smoothed sound.
- **Reset button (the circular arrow):** Throws away the rolling mean and goes back to the original, unaltered waveform and sound, and empties the Size box. It is only available while a rolling mean is applied.

Notes:
- Each time Rolling is pressed it starts again from the original sound, so applying a second size replaces the first instead of smoothing it twice.
- Averaging also lowers the volume (more so for a bigger sample size), because the highest-pitched parts cancel out. The waveform on the screen is always scaled to fill the view, so it looks full even when the sound is quieter.
- The first few samples of a file average over fewer values, because there are no samples before them.
- Dropping a new file, or pressing Clear, also removes the rolling mean and empties the Size box.

## In Action
The following video shows Squishy in action. It was run on a Mac Mini M2 Pro system. (This is from version 1.0 of the app. For the purposes of the demo, this is sufficient.)

https://github.com/user-attachments/assets/2ef54fb5-1a56-4175-82c1-e8ef57454461

You can listen to the sound change real-time by enabling the speaker on GitHub's video player.

## Building a Release
This is how a new version of Squishy is compiled, signed, notarized, and uploaded to GitHub. It is for the maintainer; you do not need any of it to build and run Squishy from source (open `Squishy.xcodeproj` in Xcode and run).

### What you need
- Xcode 27 or later, signed in to the Apple Developer account in Xcode's Settings (Accounts).
- A **Developer ID Application** certificate in the Keychain. Apple only notarizes apps signed with it; an ordinary development or "Apple Development" signature is not enough for other people's Macs.
- The [GitHub CLI](https://cli.github.com) (`gh`), signed in with `gh auth login`, and push access to the repository.

### 1. Set the version
In Xcode, select the Squishy target, then General, and set **Version** (for example `1.1`) and, if you like, **Build**. The version is what shows in the app's Info and what the zip file is named after. Commit the change, but do not run the release until everything has been **pushed** (step 5).

### 2. Archive, sign, and notarize
1. Choose the **Any Mac** destination, then **Product > Archive**. This compiles the Release configuration, with the hardened runtime on, and opens the Organizer.
2. Select the new archive and click **Distribute App**.
3. Choose **Direct Distribution** (for distribution outside the Mac App Store) and then **Distribute**. Xcode signs the app with the Developer ID certificate and sends it to Apple to be notarized. This usually takes a few minutes.
4. When the Organizer says the app is ready, click **Export Notarized App** and save it in a folder outside the repository, such as `~/Desktop/SquishyRelease`. The notarization ticket is stapled to the exported `Squishy.app`, so it also opens when the Mac is offline.

### 3. Check the app
From the folder holding the exported `Squishy.app`, make sure it is signed, notarized, and stapled:

```bash
codesign --verify --deep --strict --verbose=2 Squishy.app
spctl -a -vv -t exec Squishy.app
xcrun stapler validate Squishy.app
```

`spctl` should say `accepted` and `source=Notarized Developer ID`, and `stapler` should say `The validate action worked!`. If any of them fails, do not upload; archive again.

### 4. Make the zip
Use `ditto` rather than Finder's Compress, or `zip`, because it keeps the signature and the app's extended attributes intact. Replace `1.1` with the version from step 1.

```bash
ditto -c -k --keepParent Squishy.app Squishy-1.1.zip
```

The `Binaries/` folder in the project is a place to keep your own copies of finished builds, one folder per version (for example `Binaries/1.1/`). It is listed in `.gitignore`, so nothing in it is committed. This is deliberate: there must be one source of truth for the app people run, and that is the notarized zip attached to the GitHub release. A second copy in the repository could drift from it, and then nobody could say which one is the real build. Never commit a build, and when a build needs fixing, replace the zip on the release (`gh release upload … --clobber`) rather than adding another copy. Keeping the build outside the repository also means it can never end up inside the app itself: the `Squishy/` folder is part of the app target, so anything put there is copied into the app.

### 5. Commit and push — before the release
> [!IMPORTANT]
> **Push first, then release. Never the other way round.** `gh release create` makes the `v1.1` tag on GitHub's copy of `main`, not on your Mac's. If the version change (step 1) or anything else is still only on your Mac, the tag lands on an older commit, and the source code attached to the release will not match the zip. Moving a published tag afterwards is messy and is best avoided.

Commit everything, push it, and confirm GitHub has it:

```bash
git add -A
git commit -m "Updated for 1.1."
git push origin main
git status -sb
git fetch origin
git rev-parse HEAD origin/main
```

`git status -sb` must show `## main...origin/main` with no `ahead` or `behind`, and the two commit ids on the last line must be the same. If they are not, do not go on.

### 6. Upload to GitHub
Create the release with the zip attached, only once step 5 has checked out. This is public the moment it runs, so check the zip first.

```bash
gh release create v1.1 Squishy-1.1.zip --title "Squishy 1.1" --notes "What changed in this version."
```

The release appears on the [Releases page](https://github.com/sjrankin/Squishy/releases/latest), which is where the Download section above points. Use `--draft` to create it unpublished, review it on GitHub, and publish it from there.

Afterwards, confirm that the tag is on the commit you pushed, and that the zip is attached:

```bash
git fetch --tags origin
git rev-parse --short "v1.1^{commit}" origin/main
gh release view v1.1 --json tagName,assets --jq '{tagName, assets: [.assets[].name]}'
```

The two commit ids must match. To replace the zip on a release that already exists, use:

```bash
gh release upload v1.1 Squishy-1.1.zip --clobber
```
