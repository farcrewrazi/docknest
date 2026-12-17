# DockNest

Group related apps behind one icon in your Mac’s Dock. Click **Agents**, for example, to open a grid of your AI tools. You choose what to pin. DockNest leaves your existing Dock items and original apps in place.

**[Download the latest published release for Mac](https://github.com/farcrewrazi/docknest/releases/latest)**

Requires **Apple silicon (M1 or newer)** and **macOS 13 Ventura or later**. Each Mac has its own library. No account, sync or background helper.

![The Agents launcher opens a grid of six apps above its icon in the macOS Dock](docs/images/launcher.png)

## Install

1. Open the DMG, drag **DockNest** into **Applications**, then eject the disk image. If you downloaded the ZIP, unzip it and move the app to **Applications**.
2. Open DockNest from **Applications**. Versions 1.0.0, 1.0.1, 1.0.4 and local ad-hoc builds lack Apple notarization, so macOS may block them. Only proceed if you trust the download. See [Apple’s guide to opening apps from unknown developers](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac).
3. Pick starter categories and click **Create Selected**, or choose **Start Empty**.

DockNest requests permission to open at login on first launch from a local copy. To change this, go to **Settings → Open DockNest at login**.

## Pin your first category

1. Click **New Category** (⌘N), name it and save it. You can also open a starter category.
2. Drag apps from Finder or **All Apps** onto the category in the sidebar. To add several at once, Command-click them in **All Apps** and choose **Add Selected**.
3. Click **Add to Dock** and choose where you want the icon. **You make the final drag** in either case.

| Where you want it | What to drag | What opens |
| --- | --- | --- |
| Between apps, on the Finder side of the divider | Drag the prepared icon directly from the setup window, or click **Show App in Finder** and drag the exported app. | An animated grid. Try **Test Launcher** first. Click outside or press Esc to close it. |
| Beside Downloads, near Trash | Expand **Native folder stack**, click **Show Folder in Finder** and drag the folder to the Dock. | A macOS stack of Finder aliases. Control-click the pin and choose **Display as → Folder** and **View content as → Grid**. |

## Customize a category

Use **Sort by** beside the category search field. Choose **Manual**, clear any search and drag an app to its new position. Nearby apps move aside to show where it will land. Drop to save automatically. Choose **Name A–Z** or **Name Z–A** to sort new apps automatically. Switching back to **Manual** restores your layout with new apps at the end.

Reopen the animated launcher to see the saved order. For native folder stacks, use the Dock pin’s own **Sort by** menu.

Open **Manage → Edit Category** to change its name, icon or animation.

- **Mosaic** shows up to four app icons. **Symbol** lets you pick a symbol and color. **Custom** accepts PNG or ICNS artwork.
- **Animation** lets you preview Spring, Ripple, Rise or Fade. The launcher picks up changes the next time it opens. Reduce Motion uses Fade.
- After changing a name or artwork, drag the old pin out of the Dock and use **Add to Dock** again to refresh it.

## Troubleshooting

- **“Cannot sign shortcut” on 1.0.0.** Quit DockNest, replace the app in Applications with 1.0.1 or later, reopen your category and choose **Add to Dock** again. Keep your library and existing pins.

- **An app is missing.** Reconnect external drives, then choose **Settings → Repair Aliases**. If you have multiple copies of an app, add your preferred copy again using **Add Apps**.
- **A shortcut opens a fan instead of the animated grid.** Remove the folder pin and drag the exported app between Dock apps.
- **You deleted a category by mistake.** **Settings → Restore Backup** replaces your entire library with one of the last five saved configurations. Pin any restored folders again.

## Uninstall

Turn off **Open DockNest at login** and choose **Settings → Remove All Categories** to clean up generated aliases. Drag your pins out of the Dock, quit DockNest and move it to Trash.

In Finder, press ⇧⌘G and enter `~/Library/Application Support/DockNest`. Check for personal files before deleting leftover folders, backups or exported launchers in `Shortcuts`.

## Build and testing

Run `./build.sh` on an Apple silicon Mac to build and test the app and create the DMG and ZIP in `dist/`. See [build requirements](BUILD.md) and [version history](CHANGELOG.md).

Launch was tested on macOS 26.6.2. Version 1.0.1 passed signature and shortcut tests on a temporary copy from the mounted DMG. Finder installation, launching from pinned items after quitting DockNest, older macOS versions and a second Mac still need testing. [Report an issue](https://github.com/farcrewrazi/docknest/issues) with your macOS version and the steps to reproduce it.
