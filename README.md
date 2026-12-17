# DockNest 1.0.0

A personal build for Apple silicon Macs running macOS 13 or later. Each Mac has its own library. No sign-in, syncing or background helper.

## Install

1. Open DockNest-1.0.0.dmg and drag DockNest to Applications. Alternatively, expand the ZIP and move DockNest.app to Applications.
2. Eject the image and open the copy in Applications. This build is ad-hoc signed. A Mac receiving it may block launch because it has no verified developer identity or notarization. Check the source and provenance before deciding whether to allow it. See [Apple’s guide to opening apps](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac).
3. Choose starter categories or Start Empty. No changes are made to Dock preferences.
4. DockNest requests Open at Login on first launch from a local copy. Check Settings for the switch or approve in System Settings → General → Login Items if prompted. Keep the app in its final location.
5. Select Add to Dock and choose one of the following options.

**Among apps** — Drag the prepared .app icon between Dock apps or use Show App in Finder. Test Launcher opens the actual grid. Clicking opens an animated app grid. Replace shortcuts from the earlier Finder version once. Use Manage → Edit Category → Animation to preview and save Spring (default), Ripple, Rise or Fade independently for each category. The grid reads changes on its next launch. Reduce Motion uses Fade. Click outside or press Escape to dismiss. Each export captures the current name and icon. Replace the pin after artwork changes. Remove obsolete shortcut bundles from ~/Library/Application Support/DockNest/Shortcuts when no longer needed.

**Alongside Downloads** — Choose Native folder stack → Show Folder in Finder and drag the category folder to the folders section. Control-click the Dock item, choose Display as Folder to show its artwork and View content as Grid for a native stack. If existing artwork is missing, use Settings → Repair Aliases and re-add the folder if necessary. Both options work after quitting DockNest.

## Personalize

Use Command-N to create a category. Drag apps onto a category from Finder or All Apps. For multiple selections use Command-click and Add Selected. Add Apps lets you browse external drives. Use Manage to rename, duplicate, change artwork or remove a category. Mosaic shows up to four apps. Symbol supports color and a searchable selection of symbols. Custom accepts PNG or ICNS.

## Recovery and removal

Connect any external drives before using Settings → Repair Aliases. For apps with multiple copies, add the preferred copy again. The app identifies duplicates by bundle identifier. If a Dock shortcut stops working after a rename or restore, drag the old shortcut out and add the folder again. Choose Settings → Restore Backup to replace all categories with a prior configuration. The five most recent saves are retained locally.

Use Settings → Remove All Categories to clean up generated aliases. Drag obsolete shortcuts out of the Dock. Quit DockNest and move the app to Trash. Inspect ~/Library/Application Support/DockNest in Finder before removing remaining data. It contains configuration, backups, and any personal files left inside category folders. Keep anything you need.
