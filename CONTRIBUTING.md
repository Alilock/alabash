# Contributing to Alabaş

**Pull requests are welcome!** English and Azerbaijani are both welcome in issues and pull requests.

1. Fork the repository and create a short-lived branch from `main`.
2. Keep the change focused. For a new message, edit `Greeting` in `Sources/Community.swift` and include English and Azerbaijani text. For changes to camera permissions, data storage or update behavior, please open an issue first.
3. With Xcode installed, run `./make.sh .build/Alabash.app`. The build runs tests and verifies the app signature. Add a regression test for behavior changes when possible.
4. Try the affected flows. For overlay changes, test Manual and On contact modes without a camera, Return to authenticate, and more than one display if available. Check that a closed gate cannot be dismissed by a camera result.
5. Open a PR describing the problem, the change and what you tested. Mention any untested hardware or macOS versions. Use the built-in preview or a clean desktop for screenshots.

Never attach raw camera images, face profiles, Keychain data, credentials or screenshots of private chats. Keep camera processing local. Include attribution and a redistributable license for any new assets. Contributions to the app are under the project's MIT license. The bundled model has a separate license.

## Maintainers

For a release, increment both version fields in Info.plist. Run `./package.sh` from a clean checkout. Attach the verified disk image and its SHA-256 to a stable GitHub Release tagged `vMAJOR.MINOR.PATCH`. Set it as the latest release so existing installations can discover it. Label prereleases as such.
