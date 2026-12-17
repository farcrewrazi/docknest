# DockNest
This is the working project for DockNest 1.0.0, a native SwiftUI and AppKit macOS Dock organizer. Read README.md, BUILD.md and CHANGELOG.md for setup, tests and known limitations. Edit Sources/DockNest here. Design contains the original web concept only. Run ./build.sh for the arm64 app, DMG and ZIP in dist.

Keep the existing Dock visible and unchanged. Generate native folders of Finder aliases. Users pin each group manually alongside Downloads. Preserve unrelated files and original apps. No background service, private Dock preferences or syncing. Each Apple silicon Mac running macOS 13+ gets separate groups.

The first build launched on macOS 26.6.2 and passed temporary alias tests. Still unverified are real Dock pinning and launch after quit, installation from a mounted DMG, older macOS versions and another Mac. The personal build is ad-hoc signed. Use temporary folders for tests and leave the live Dock alone unless asked.
