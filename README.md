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

## Rationale
This program was written out of a sense of curiosity and a desire to amuse a friend. A more production-worthy program would not use the window size for adjustments (simple sliders would suffice). However, the stretching/contracting of the user interface to control the sound satisfies my sense of whimsy.

## Test Data
I used an `.oga` file from Wikimedia Commons that is in public domain: https://commons.wikimedia.org/wiki/File:Rimsky-Korsakov_-_flight_of_the_bumblebee.oga. This file was created by a US government employee in the course of his duties, and by US law, is in public domain.

This file cannot be uploaded to GitHub because it is not a supported type.

## Running
When Squishy first loads, the user will see the start up view with a sine wave flowing through. The sine wave is only an affection and has no functionality.

https://github.com/user-attachments/assets/56d8d89a-9f43-4b16-9547-11c05b9cc4b6

The user loads a sound file by dragging and dropping it onto Squishy's window.

Pressing the Play button will play the sound, and the Pause button pauses. The Clear button (the X) stops the playing, removes the sound file from the program, and redisplays the sine wave. (The separate Reset button, the circular arrow, only undoes the rolling mean; see [Rolling Mean](#rolling-mean) below.)

### User Interface

<img src="Images/SquishyInterface.png" alt="Image of Squishy to point out the features of the user interface." width="500">

Squishy's interface is straightforward. The top line shows the name of the file being processed (or if no file is loaded, instructions on dropping a file). The primary display is the waveform of the file (or moving sine waves if no file loaded). 

When the file is playing, the user can tap on a location and the playback will move to that position.

The column to the left (which shows `1.00` in the example above) is the current mutliplier for the pitch. Reducing the height of the window reduces the pitch. Increasing the height of the window increases the pitch. The number will change to reflect the pitch.

Under the waveform, is a number (`1.00` in the example above) which is the current multipier for the duration of the sound. Increasing the width of the window increases the duration of the sound, and decreasing the width of the window decreases the duration of the sound. The value of the number will change to reflect the width.

Double clicking the waveform will restore the window to default values (`1.00` for the height and `1.00` for the width).

The bottom row has the playback controls (Play, Pause, and Clear) on the left, followed by the rolling mean controls (a sample size box, a Rolling button, and a Reset button), and on the right the elapsed time and total time (which changes with the width of the window).

### Rolling Mean
The rolling mean smooths the sound. Each sample is replaced by the average of itself and the samples before it, starting at the beginning of the file and going to the end. The waveform shows the smoothed result and Squishy plays it, in the same way as the original sound. Stretching the window to change the speed and pitch still works.

- **Size box:** Type the sample size, the number of samples to average, as a whole number of 1 or more. A small number (such as `8`) takes off a little of the harshest high frequencies; a large one (such as `500`) removes most of them and makes the sound duller. The box and the Rolling button are only available once a file's waveform has been drawn.
- **Rolling button:** Applies the rolling mean with the size in the box. Pressing Return in the box does the same. If the sound is playing, it carries on from the same place with the smoothed sound.
- **Reset button (the circular arrow):** Throws away the rolling mean and goes back to the original, unaltered waveform and sound. It is only available while a rolling mean is applied.

Notes:
- Each time Rolling is pressed it starts again from the original sound, so applying a second size replaces the first instead of smoothing it twice.
- Averaging also lowers the volume (more so for a bigger sample size), because the highest-pitched parts cancel out. The waveform on the screen is always scaled to fill the view, so it looks full even when the sound is quieter.
- The first few samples of a file average over fewer values, because there are no samples before them.
- Dropping a new file, or pressing Clear, also removes the rolling mean.
- The picture of the interface above was taken before the rolling mean controls were added.

## In Action
The following video shows Squishy in action. It was run on a Mac Mini M2 Pro system. (This is from version 1.0 of the app. For the purposes of the demo, this is sufficient.)

https://github.com/user-attachments/assets/8705e875-e40f-4d62-9f2f-72ae7d473c57

You can listen to the sound change real-time by enabling the speaker on GitHub's video player.



