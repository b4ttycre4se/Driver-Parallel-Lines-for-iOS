| **Project status:** Driver: Parallel Lines for iOS has been developed and only tested on an iPhone 14 Pro Max; other devices have not been verified yet. |
|:--|

<div align="center">

An unofficial iPhone and iPad port of **Driver: Parallel Lines** (PC), with touch controls that switch between driving and on foot, a picture that fills the whole screen and a native-feeling front end. It plays from your own copy of the game.

<a href="https://en.wikipedia.org/wiki/Driver:_Parallel_Lines">
  <img src="https://upload.wikimedia.org/wikipedia/en/f/f1/Driver_-_Parallel_Lines_Coverart.jpg" alt="Driver: Parallel Lines cover art" width="260">
</a>

[![Latest release](https://img.shields.io/github/v/release/b4ttycre4se/dpl?label=release&color=brightgreen)](https://github.com/b4ttycre4se/dpl/releases/latest)
[![iOS 18+](https://img.shields.io/badge/platform-iOS%2018%2B%20(arm64)-000000?logo=apple&logoColor=white)](https://github.com/b4ttycre4se/dpl/releases)
[![Built with BCD](https://img.shields.io/badge/built%20with-BCD-orange)](#credits)
[![Open issues](https://img.shields.io/github/issues/b4ttycre4se/dpl?label=issues)](https://github.com/b4ttycre4se/dpl/issues)
[![Pull requests](https://img.shields.io/github/issues-pr/b4ttycre4se/dpl?label=pull%20requests)](https://github.com/b4ttycre4se/dpl/pulls)

[Download latest release](https://github.com/b4ttycre4se/dpl/releases/latest) · [Report an issue](https://github.com/b4ttycre4se/dpl/issues) · [Contribute](https://github.com/b4ttycre4se/dpl/pulls)

</div>

---

## About

**Driver: Parallel Lines for iOS** is made to feel like a native port. You open it, it starts the game, and the controls change as you do: walking, driving, menus, map and cutscenes. You are not poking at a Windows desktop or juggling a keyboard overlay.

It is not a native port, and it doesn't pretend to be. Underneath, the original Windows game runs through **BCD**, built on Wine (see Credits). The difference is everything wrapped around it: a simple installer, touch controls designed for this one game, its own settings screen, a proper widescreen picture, and fixes for the things that gave away that it was a PC game.

A true native port can take months or years of hard work, if it happens at all. This approach gets much of that feel far sooner, using your own copy of the game. It was built and tuned on an **iPhone 14 Pro Max**, where it mostly holds 60 FPS in my testing. How well it runs on other devices depends on the hardware.

No game files are included or downloaded. You supply your own PC copy.

This is my second Driver port. The first is [DRIV3R for iOS](https://github.com/b4ttycre4se/DRIV3R-for-iOS).

## What's next

If people like this, I'd love to give more games the same treatment, to enjoy until proper, official, stable ports come along. Let me know through [issues](https://github.com/b4ttycre4se/dpl/issues).

## Screenshots

All taken on an iPhone 14 Pro Max.

![On foot in New York](screenshots/on-foot.jpg)
![Driving towards the Manhattan skyline](screenshots/driving.jpg)

## What game files you need

**Recommended: the GOG version of Driver: Parallel Lines.** This is the version the port was made with. You can add it in either of two ways.

**The GOG setup files.** Download the offline installer from your GOG library. It is one setup `.exe` and its `.bin` files:

`setup_driver_….exe` · `setup_driver_…-1.bin` · `setup_driver_…-2.bin`

**Or: an installed game folder.** The folder that contains `DriverParallelLines.exe` and the `Cities` folder.

Other PC versions, such as Steam, Ubisoft Connect and the original disc, have not been tested. Disc images (ISO) are not supported yet. Console versions (PS2, Xbox, Wii) will not work.

## Requirements

- An iPhone or iPad on **iOS 18 or later**. Only the iPhone 14 Pro Max has been tested.
- **JIT enabled.** The app does not enable it for you. If you use StikDebug inside LiveContainer, turn on **Use LiveContainer's Bundle ID**.
- The game files described above.
- If you're using LiveContainer and can't select your files, hold down the app in LiveContainer, enable **Fix File Picker**, then try again.
- About **5.5 GB of free storage** for the game, on top of the setup files. You can delete those once the game runs.

## Installing

1. Sign and install the IPA with your usual sideloading tool.
2. Copy your game files somewhere the Files app can see them.
3. Open the app with JIT enabled.
4. Tap **Choose setup files** and select the setup `.exe` and all its `.bin` files together. For an installed copy, or a folder holding the setup files, tap **Choose a folder** instead.
5. Keep the app open while it installs. The game starts when it is done.
6. After that, opening the app starts the game.

## Touch controls

The layout changes by itself as you move between menus, walking, driving and cutscenes. It follows what the game itself is doing, so there is no button for switching. The buttons are placed around the game's own speedometer, health display and minimap.

| On foot | Driving |
|:--|:--|
| Move stick | Steer left and right |
| Drag right side to look | Drag right side to look |
| Shoot, lock on, free aim | Accelerate |
| Draw or holster | Brake and reverse |
| Reload, next weapon | Handbrake |
| Crouch | Nitro |
| Enter vehicle, action | Exit vehicle, horn |
| | Shoot, camera view |

**Menus** have arrows, OK and Back, a keyboard button for typing names and a mouse button for anything that needs a pointer.

**Cutscenes** have a skip button. When the game says **Press Space**, tap the tick.

## City map

The map button opens the game's own map. Drag to move it, zoom with the plus and minus buttons, step through the places on it, set a waypoint, or go to the chosen job.

## Settings

Tap the gear for the app's own settings:

- **Camera speed.**
- **Picture:** Standard is 720 lines. Sharp draws nearly twice as many pixels and needs more power.
- **Frame rate:** 30 or 60 FPS.
- **Retry failed job:** use this when the game offers a retry after a failed job.
- **Quit game** and **Licences** are here too.

## What makes it feel native

- Opens straight into the game, with no desktop or launcher to get through.
- The logo film at the start is skipped.
- The game and its menus fill the whole screen, with no stretching of the text and dials.
- The camera follows your finger while you drive, then returns by itself.

## Good to know

- Picture and frame rate changes apply the next time the game starts.
- The app sets the resolution itself, so changing it in the game's own Video options does nothing.
- For the steadiest frame rate, turn **Anti-aliasing** off in the game's Video options.
- Short hitches can happen while the city loads as you drive.
- **Quit game** closes the app at once. Unsaved progress is lost.
- The game's change from 1978 to 2006 has not been tested yet. Save before you reach it, and please [report](https://github.com/b4ttycre4se/dpl/issues) how it goes.

## Credits

- Includes work from [BCD](https://github.com/thebcd69/bcd-games) by thebcd69, which is built on [Madeira](https://github.com/willfaust/Madeira) by Will Faust and on Wine.
- [Widescreen Fixes Pack](https://github.com/ThirteenAG/WidescreenFixesPack) and [Ultimate ASI Loader](https://github.com/ThirteenAG/Ultimate-ASI-Loader) by ThirteenAG.
- [innoextract](https://github.com/dscharrer/innoextract) by Daniel Scharrer, used to unpack the setup files.
- **iOS port** by b4ttycre4se.

## Licence

Free software under the **GNU General Public License version 3**, with the additional terms of BCD's section 7. See `LICENSE` and `LICENSE-BCD.md`.

*Driver: Parallel Lines*, *Driver* and their trademarks belong to their owners. This is an unofficial fan project and is not affiliated with or endorsed by them.
