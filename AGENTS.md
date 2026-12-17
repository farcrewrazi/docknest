# DockNest
This is the working project for DockNest, a native SwiftUI and AppKit macOS Dock organizer. Read README.md, BUILD.md and CHANGELOG.md for setup, tests and known limitations. Edit Sources/DockNest here. Design contains the original web concept only. Run ./build.sh for the arm64 app, DMG and ZIP in dist.

Keep the existing Dock visible and unchanged. Generate native folders of Finder aliases. Users pin each group manually alongside Downloads. Preserve unrelated files and original apps. No background service, private Dock preferences or syncing. Each Apple silicon Mac running macOS 13+ gets separate groups.

The first build launched on macOS 26.6.2 and passed temporary alias tests. Still unverified are real Dock pinning and launch after quit, installation from a mounted DMG, older macOS versions and another Mac. The personal build is ad-hoc signed. Use temporary folders for tests and leave the live Dock alone unless asked.

## Versioning and publication

- For every patch, increment the patch number in `Info.plist` (`CFBundleShortVersionString`, for example 1.0.2 → 1.0.3) and increment `CFBundleVersion` by one. Use a requested minor or major version when specified. Keep the same version when finishing or retrying the same unpublished patch. Never reuse a published version or move a release tag.
- Update `CHANGELOG.md`, `RELEASE.md` and current package examples in `BUILD.md`. Preserve historical version references. Run `./build.sh` and verify the app version, build number, tests and versioned packages before reporting the patch complete.
- A user request to push to GitHub, the Git repository or `origin` also authorizes and requires publishing the corresponding GitHub Release unless the user explicitly opts out. A local patch alone does not authorize a push or publication.
- Push the intended commit and matching `vX.Y.Z` tag to `origin`. Confirm the tag points to that commit. Monitor the release workflow and use the draft it creates. Follow the public release steps in `BUILD.md` for that commit, attach the verified notarized DMG and its SHA-256 checksum, ensure the release notes describe the actual package and publish the release as Latest.
- Verify the release is public, the tag and downloads match the version and the checksum matches the download. Return the release URL. If signing, notarization, permissions or CI block publication, report the specific blocker and what was pushed or drafted. A draft alone does not complete a push request.
