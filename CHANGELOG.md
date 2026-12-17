# DockNest 1.0.4

- Fixed a jump back to the original slot when releasing an app after dragging it in Manual mode.

# DockNest 1.0.3

- Moved sorting into the category toolbar. Manual mode now opens a gap as you drag and saves on drop.
- Clear a category search to reorder the full grid.

# DockNest 1.0.2

- Added Arrange Apps to each category. Drag or click two apps to swap positions in the animated launcher.
- Added automatic name sorting in both directions. Switching back to Manual restores the saved layout.
- New apps appear at the end of the manual layout. Adding an existing app again preserves its position.

# DockNest 1.0.1

- Switched DMG packaging to APFS and added strict verification and shortcut tests on a temporary installation from each mounted image.
- Fixed “Cannot sign shortcut” when the installed launcher carries Finder metadata. Existing pins and categories need no migration.
- Added an installed-launcher regression test and included codesign diagnostics in export errors.
- Sign the embedded launcher before the app. Future tags after v1.0.1 prepare a draft for independently notarized downloads.

# DockNest 1.0.0

- Added animated category launchers alongside native folder stacks, per-category animation settings and Open at Login.
- Added local management of native Dock folders with Finder aliases.
- Added starter groups, application discovery, multiple selection, custom artwork, and folder setup instructions.
- Added local backups, recovery and cleanup.
- Built for arm64 with macOS 13.0 minimum. First launch verified on macOS 26.6.2. Older releases and a second Mac remain untested.
- Ad-hoc signed. No notarization. DMG checksum and embedded app bytes verified. The build shell could not mount disk images or register bundled GUI apps. The desktop session launched the app successfully. Live Dock pinning and launching from a Dock stack were not exercised.
