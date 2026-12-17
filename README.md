# DockNest 1.0.0

A personal build for Apple silicon Macs running macOS 13 or later. Each Mac has its own library. No sign-in, syncing or background helper.

## Install

1. Open DockNest-1.0.0.dmg and drag DockNest to Applications. Alternatively, expand the ZIP and move DockNest.app to Applications.
2. Eject the image and open the copy in Applications. This build is ad-hoc signed. A Mac receiving it may block launch because it has no verified developer identity or notarization. Check the source and provenance before deciding whether to allow it. See [Apple’s guide to opening apps](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac).
3. Choose starter categories or Start Empty. No changes are made to Dock preferences.
4. Select Add to Dock. Drag the folder near Trash, on the same side of the divider as Downloads. If the icon drag doesn't work, use Show in Finder and drag the actual folder.
5. Control-click the Dock folder and choose Display as Folder and View content as Grid. Repeat once for each category. Quit DockNest and click the folder to launch its apps.

## Personalize

Use Command-N to create a category. Drag apps onto a category from Finder or All Apps. For multiple selections use Command-click and Add Selected. Add Apps lets you browse external drives. Use Manage to rename, duplicate, change artwork or remove a category. Mosaic shows up to four apps. Symbol supports color and a searchable selection of symbols. Custom accepts PNG or ICNS.

## Recovery and removal

Connect any external drives before using Settings → Repair Aliases. For apps with multiple copies, add the preferred copy again. The app identifies duplicates by bundle identifier. If a Dock shortcut stops working after a rename or restore, drag the old shortcut out and add the folder again. Choose Settings → Restore Backup to replace all categories with a prior configuration. The five most recent saves are retained locally.

Use Settings → Remove All Categories to clean up generated aliases. Drag obsolete shortcuts out of the Dock. Quit DockNest and move the app to Trash. Inspect ~/Library/Application Support/DockNest in Finder before removing remaining data. It contains configuration, backups, and any personal files left inside category folders. Keep anything you need.
