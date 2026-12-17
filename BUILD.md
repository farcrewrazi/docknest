# Build DockNest

Use an Apple silicon Mac with macOS 26 SDK, Swift 6.3, Apple Command Line Tools and Python 3. No package downloads are needed. Run from the extracted project directory.

    ./build.sh

The script builds for arm64 with a macOS 13 deployment target, runs the temporary-folder checks, assembles the app, signs it, creates a ZIP and a compressed APFS DMG, then tests a temporary installation from the mounted image. Output defaults to dist. Pass an empty destination directory as the first argument for isolated builds.

For a Developer ID release set SIGN_ID to the complete Developer ID Application identity and NOTARY_PROFILE to an existing notarytool keychain profile. Running the script with both variables submits the signed DMG to Apple and staples the ticket to the DMG. The ZIP is a separate local test artifact. Without credentials packaging uses an ad-hoc signature.

## Regression checks

    export CLANG_MODULE_CACHE_PATH="$PWD/.build/cache"
    swift build --disable-sandbox
    .build/debug/DockNest --check
    codesign --verify --strict --verbose dist/DockNest.app
    hdiutil verify dist/DockNest-1.0.4.dmg

The test runner requires Notes and a writable temporary directory supporting extended attributes. It creates a temporary category, resolves a real alias, renames the category, repeats saves, verifies retention and checks cleanup with an unrelated file.

Before broad distribution test DMG installation on a separate Mac. Exercise onboarding, all icon styles, multiple drops, missing apps, repair, duplicate names, backup restoration, light and dark appearances, and removal. Verify a pinned folder expands and launches its apps with DockNest closed. Test on the oldest supported system as well as the current release.

## Prepare a public GitHub release

1. Join the [Apple Developer Program](https://developer.apple.com/programs/enroll/). The account holder can [create a Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates). Install it in the keychain on the Mac with its private key. If the key already lives on another Mac, sign there or securely transfer the identity with its private key.
2. Run `security find-identity -v -p codesigning` and copy the complete Developer ID Application name. Run `xcrun notarytool store-credentials DockNest` interactively with your Apple Account, Team ID and app-specific password. Keep credentials out of Git.
3. Build from the exact release commit into a fresh directory. Replace the example identity below.

       export SIGN_ID="Developer ID Application: Your Name (TEAMID)"
       export NOTARY_PROFILE=DockNest
       ./build.sh dist/public
       cd dist/public
       spctl --assess --type open --context context:primary-signature -v DockNest-1.0.4.dmg
       shasum -a 256 DockNest-1.0.4.dmg > SHA256SUMS.txt

4. Confirm Apple accepted the submission and stapler validation passed. Only the v1.0.1 and v1.0.4 tags publish ad-hoc packages directly. For later releases update the example version above. Pushing a later version tag creates an empty GitHub draft. Attach only the stapled DMG and its checksum. Keep the separately built ZIP private. Test a quarantined download on a clean Mac before publishing. Check the installed app with `spctl --assess --type execute -v /Applications/DockNest.app`, then test Add to Dock and Test Launcher.

The dynamically generated category apps are signed locally. Apple notarization covers the distributed package. A standard first-open confirmation may still appear.
