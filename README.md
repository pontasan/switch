# Switch

**English** | [日本語](README.ja.md) | [简体中文](README.zh-CN.md) | [한국어](README.ko.md)

**A macOS menu bar window switcher. Jump straight to the window you want, by name, in one click.**

With a dozen projects open, finding the right window means hunting through look-alikes. Switch lists every app's windows by name: Word by document, VS Code by workspace. Click one and it fills the screen while the rest of that app's windows minimize. Shift-click several and they line up side by side.

![Switch in action](Resources/demo.gif)

## How It Works

Click the menu bar icon, pick an app on the left, then pick a window on the right.

- **Click** — show that window alone, filling the screen
- **Shift+click** — pick several, numbered in click order. Release Shift and they line up side by side, left to right
- **Delete** — quit the selected app, the same way its Quit menu does. If the app asks about unsaved work, you still get to answer
- **Esc** — close the panel
- **Next window shortcut** (``Command+` `` unless changed in System Settings) — opens this panel, whatever the number of windows on show. Switch takes the shortcut over from macOS, and it keeps working while another app has a password field open. Press again to move down the list, add Shift to move back up, use the up and down arrows, or type a letter or digit to go to the next window starting with it, and release to show that window

Only the app you picked changes. A minimized window you pick comes back, and that app's other windows minimize. Filling the screen and minimizing can each be turned off in [Settings](#settings).

Most apps are listed with their window titles, for the current Space and minimized windows.

## Built for VS Code

Working on many projects at once? Switch lists VS Code windows by workspace name, even untitled workspaces whose window titles can't tell them apart. Windows on other Spaces are listed too, and Switch takes you straight there.

Windows without a workspace, such as an empty window, appear under a separate **Other Windows** section.

![Switching between VS Code workspaces with Switch](Resources/demo2.gif)

Switch shows the window you pick and minimizes the rest. From there, press the next window shortcut (``Command+` `` by default) to switch to a minimized window from the keyboard.

![Switching to minimized VS Code windows with the keyboard](Resources/demo3.gif)

## Go Round Pinned Windows

Out of all your windows, pin the few you are working on now. The next window shortcut (``Command+` `` by default) then goes round those alone, however many other windows the app has, so one key takes you back and forth between them. To pin a window, click the pin at the left of its row in the panel. Pin two or more windows of the same app.

<img src="Resources/pinned-cycle.svg" alt="Each press of the next window shortcut goes from kilo-app to server to Welcome and back to kilo-app, skipping the windows that are not pinned" width="620">

In the panel, an orange line joins the pinned windows and points back to the first, so you can see the round. The arrow keys and letters still reach every window.

<img src="Resources/pinned-windows.png" alt="Three pinned windows joined by an orange line, with the shortcut on the next one" width="350">

## Settings

Right-click the menu bar icon and choose `Settings`, or click the gear at the bottom right of the panel. Changes apply right away and stay after a restart.

| Right-click the menu bar icon | Gear at the bottom right of the panel |
| --- | --- |
| <img src="Resources/settings-menubar.png" alt="The right-click menu with Settings open, listing every setting" width="463"> | <img src="Resources/settings-menu.png" alt="The settings menu opened from the gear" width="300"> |

| Setting | Default | What it does | Useful when |
| --- | --- | --- | --- |
| `Arrange Windows Automatically` | on | Fits the chosen windows to the screen, side by side if several | Turn off on a wide display or the Apple Vision Pro virtual display, to keep each window's size and place |
| `Center Windows on Display` | off | Moves the chosen windows to the center of the display at each switch, keeping their size (side by side if several). Turning it on turns off `Arrange Windows Automatically`, and the other way round | Turn on for the Apple Vision Pro virtual display or a wide display, to bring the window in front of you without resizing it |
| `Minimize Other Windows` | on | Sends the app's other windows to the Dock | Turn off to keep other windows in view |
| `Show Panel in Center of Display` | off | Opens the panel in the center of the display instead of below the menu bar icon | Turn on when the icon is far from where you work, as on a wide display |
| `App Menu in Menu Bar` | `Off` | Repeats the front app's menu titles in the middle of the menu bar. Clicking one opens that menu, and choosing an item chooses it in the app. Items the real menu shows only while a key such as Option is held are hidden the same way for the Apple menu, the items macOS adds to every app, and items the app's own interface files mark; any other such item is always listed. Needs the Accessibility permission Switch already uses; without it nothing is shown. The submenu turns it on by choosing where it goes: `Automatic` (in the menu bar where its middle is free, on glass just below it where the middle is taken, and not at all on a display with a notch, where the real menu is near; judged for the display the front window is on), `In Menu Bar`, or `Below Menu Bar on Glass` | Turn on for a wide display or the Apple Vision Pro virtual display, where the real menu is far to the left |

| | |
| --- | --- |
| `Arrange Windows Automatically` | <img src="Resources/settings-arrange.svg" alt="Arrange Windows Automatically" width="520"> |
| `Minimize Other Windows` | <img src="Resources/settings-minimize.svg" alt="Minimize Other Windows" width="520"> |
| `Show Panel in Center of Display` | <img src="Resources/settings-center.svg" alt="Show Panel in Center of Display" width="520"> |

## Handy Details

- **See what's on show** — every window that is not minimized stands out in color, including windows side by side
- **Turn Switch off for an app** — flip the switch at the left of an app's row, and Switch leaves that app alone. While it is in front, the next window shortcut does what macOS does, and the panel does not switch, arrange or minimize its windows. Apps turned off move to the bottom of the list with their icons in grey. Every app is on to begin with<br>
  <img src="Resources/app-switch-off.png" alt="Google Chrome turned off at the bottom of the list, with a note that Switch is off for it above its faded windows" width="600">
- **Pin what you use** — pinned windows stay at the top of their app's list, and the pins survive a restart
- **Opens instantly** — the panel shows right away and updates as apps answer, so a busy app can't hold it up
- **Fits its contents** — the panel is as tall as the list needs
- **Liquid Glass** — the panel uses the standard macOS glass
- **Launch at login** — on from the first launch. Turn it off with `Launch at Login` in the right-click menu

## The App Menu, Right Where You Work

On a wide display or the Apple Vision Pro virtual display, the menu bar stretches so far that the app's menus end up at the **far left edge** of the screen. **Every time you need File or Edit, you have to drag the pointer all the way across the screen and back.**

Switch also shows the current app's menus in the middle of the menu bar.

<p>
<b>In the middle of the menu bar</b><br>
Click a title and the usual menu opens right there.<br>
<img src="Resources/app-menu-in-menubar.png" alt="VS Code's menus, Code, File, Edit, Selection, View, Go, Run, Terminal, Window and Help, in the middle of the menu bar" width="620">
</p>

<p>
<b>On glass below the menu bar</b><br>
Choose <code>Below Menu Bar on Glass</code> to show the menus on a glass strip just below the menu bar, as here on a MacBook with a notch. <code>Automatic</code> leaves a display with a notch alone.<br>
<img src="Resources/app-menu-on-glass.png" alt="StarUML's menus on a glass strip just below the menu bar, in the middle of the screen, while the real ones stay at the left" width="820">
</p>

<p>
<b>Turn it on</b><br>
Choose where the menus go under <code>App Menu in Menu Bar</code> in <a href="#settings">Settings</a>. <code>Automatic</code> decides for each display. It is off by default.<br>
<img src="Resources/app-menu-settings.png" alt="Settings, App Menu in Menu Bar, with Off, Automatic, In Menu Bar and Below Menu Bar on Glass" width="420">
</p>

## Privacy and Security

Zero third-party dependencies, and nothing that connects to a network. Switch does not sandbox, because macOS does not let a sandboxed app control other apps' windows, so it is distributed outside the App Store. Releases are code signed and notarized by Apple.

Switch needs the Accessibility permission to read and arrange windows, and asks for it on launch. It starts working as soon as you allow it, without a restart.

One private API is used: `_AXUIElementGetWindow`, which ties an Accessibility window to its window number.

## Built for pterm

Natively supports [pterm](https://github.com/pontasan/pterm), a terminal app that manages multiple terminals in a single window.

Get pterm: https://github.com/pontasan/pterm

## Requirements

- macOS 26 (Tahoe) or later
- Apple silicon

## Install

1. Download `switch-darwin-arm64.zip` from the latest [release](../../releases).
2. Double-click the zip to unzip it.
3. Drag `Switch.app` into your `Applications` folder.
4. Open `Switch.app`. It has no Dock icon or window: look for its icon in the menu bar.

### Allow Accessibility

Switch needs the Accessibility permission to read and arrange windows. macOS asks for it on the first launch: open System Settings from that dialog, then turn on **Switch** in the list.

To get there yourself on **macOS 27**:

1. Open the Apple menu and choose **System Settings**.
2. Click **Privacy & Security** in the sidebar.
3. Click **Device Control and Data Access**.
4. Turn on **Switch** in the list.

On **macOS 26**:

1. Open the Apple menu and choose **System Settings**.
2. Click **Privacy & Security** in the sidebar.
3. Click **Accessibility**.
4. Turn on **Switch** in the list.

If you dismissed the dialog, click the menu bar icon and use **Open Settings** in the panel to bring it back.

## Development

```bash
make test    # unit tests
```

Building the app needs a signing identity, because macOS ties the Accessibility permission to it. Put yours in `local.mk`, which git ignores:

```make
IDENTITY = Developer ID Application: Your Name (TEAMID)
```

Then use `make run` to build and launch a debug build, or `make build` for a release build.

## License

[MIT](LICENSE)
