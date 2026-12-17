# Build DockNest

Use an Apple silicon Mac with macOS 26 SDK, Swift 6.3, Apple Command Line Tools and Python 3. No package downloads are needed. Run from the extracted project directory.

    ./build.sh

The script builds for arm64 with a macOS 13 deployment target, runs the temporary-folder checks, assembles the app, signs it, creates a ZIP and converts a Finder-compatible HFS image to a compressed DMG. Output defaults to dist. Pass an empty destination directory as the first argument for isolated builds.

For a Developer ID release set SIGN_ID to the complete Developer ID Application identity and NOTARY_PROFILE to an existing notarytool keychain profile. Running the script with both variables submits the signed DMG to Apple and staples the ticket to the DMG. The ZIP is a separate local test artifact. Without credentials packaging uses an ad-hoc signature.

## Regression checks

    export CLANG_MODULE_CACHE_PATH="$PWD/.build/cache"
    swift build --disable-sandbox
    .build/debug/DockNest --check
    codesign --verify --strict --verbose dist/DockNest.app
    hdiutil verify dist/DockNest-1.0.0.dmg

The test runner requires Notes and a writable temporary directory supporting extended attributes. It creates a temporary category, resolves a real alias, renames the category, repeats saves, verifies retention and checks cleanup with an unrelated file.

Before broad distribution test DMG installation on a separate Mac. Exercise onboarding, all icon styles, multiple drops, missing apps, repair, duplicate names, backup restoration, light and dark appearances, and removal. Verify a pinned folder expands and launches its apps with DockNest closed. Test on the oldest supported system as well as the current release.
