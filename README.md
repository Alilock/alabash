# Alabaş 🐾

A little 3D guard dog for the Mac menu bar. Built after coworkers discovered that an unattended Teams window was a great place to promise everyone lunch.

[Download for Apple silicon](https://github.com/Alilock/alabash/releases/latest) · [Azərbaycan dilində](README.az.md) · [Pull requests welcome](CONTRIBUTING.md)

![Alabaş walks across the desktop, turns to check the visitor and guards a sliding gate](docs/patrol.gif)

**For office pranks and short breaks.** Alabaş displays an overlay that can be quit or bypassed. Use **Control–Command–Q** to lock macOS before leaving sensitive work unattended.

## Getting started

1. On macOS 14 or later, download the latest DMG and drag Alabash into Applications. The current build is locally signed and has no Apple notarization. macOS may block it. You can also [build from source](#build-from-source).
2. Open the paw menu and try the eye button. Preview never blocks input. Sound plays only if you choose **Test bark** in the preview.
3. Choose a mode. Everything works without a camera. To recognize your return, open **Settings → Camera**.
4. Once the gate closes, press **Return** or **Open screen** and authenticate with macOS. Alabaş never handles your password.

<img src="docs/menu.png" width="346" alt="Alabaş menu with the three protection modes and pause control">

| Mode | What happens |
| --- | --- |
| Manual | Choose **Cover now** or enable the **⌃⌥⌘G** shortcut in General. |
| Immediate | After the idle timer and optional camera check, the gate closes across all displays if you aren't recognized. |
| On contact | Your desktop stays visible. Once the transparent overlay is ready, the dog intercepts the first click, key, scroll or deliberate pointer movement and checks the camera if enabled. |

**General** offers a 10, 20, 30 or 60 second timer, five message presets, a custom message of up to 70 characters, launch at login, a synthesized bark and optional sleep prevention for up to 15 minutes. Pause automatic protection for 5, 15 or 30 minutes from the menu. The interface follows your preferred language, with English and Azerbaijani available.

## Privacy and limits

- The computer remains accessible before the timer and initial camera check finish. The overlay relies on ordinary app windows and keyboard focus. Other windows can take focus. Screen automation can trigger the dog.
- Recognition uses Apple Vision and a local Core ML model. The app saves a numeric face profile in Keychain, never camera frames. Remove your profile in **Settings → Camera → Delete profile** before uninstalling if you want to erase it.
- **Open on match** is optional and only dismisses a transparent overlay. A photo or video could fool this webcam check. If a person is visible but the face is unclear, Alabaş waits up to five seconds from first contact while intercepting input. If recognition still fails the gate closes quietly.
- The app sends no images or face profiles over the network. Update checks contact GitHub only when requested or enabled. There is no analytics service.

## Updates

Choose **Settings → About → Check for updates** or enable the daily check at launch and when opening the menu. A newer stable release adds an **Update** link to the menu. This opens GitHub Releases. Quit Alabaş, replace the app in Applications and reopen it. A local rebuild or update may require new camera or Keychain approval.

## Build from source

With Xcode installed and its command line tools selected, run the following from the repository root. Quit any other copy first.

```sh
./make.sh .build/Alabash.app
open .build/Alabash.app
```

The script runs behavior tests, compiles the Swift sources and bundled Core ML model, and verifies a local signature. No package manager, API key or model download is required. Run `./package.sh` to build and verify a DMG for your Mac's architecture.

## Contributions

**Pull requests are welcome!** A new greeting, a clearer translation, a bug fix or an accessibility improvement is a great first contribution. See [CONTRIBUTING.md](CONTRIBUTING.md) for the short checklist. Please keep real camera frames, face profiles and workplace data out of issues and PRs.

## License and credits

Alabaş code, original dog artwork and synthesized sound are available under [MIT](LICENSE). The bundled [OpenCV Zoo SFace 2021dec model](https://github.com/opencv/opencv_zoo/tree/main/models/face_recognition_sface) was converted from ONNX to Core ML for Alabaş and retains its [Apache 2.0 license](SFace-LICENSE.txt).

Original ONNX SHA-256 `0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79`. Converted model SHA-256 `4aeb43ad48854992e4cc5d8d7320f435208e94357fd963af1261dcd9c7ae2697`.
