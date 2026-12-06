# meme for macOS 🐾

A little illustrated cat who walks across your monitors, chases a ball, and occasionally judges your tab count. When it’s time to rest your eyes, she asks from a speech bubble right on your desktop.

[![Animated demo of meme walking across the desktop, offering an eye break, and switching to Nova for a flight](docs/images/meme-demo.webp)](docs/images/meme-demo.mp4)

[Watch the full demo (22 seconds, MP4)](docs/images/meme-demo.mp4)

**[Download for Apple Silicon](https://github.com/alenjosesr/meme/releases/latest)** · [Installation](#install-on-your-mac) · [Build from source](#build-from-source)

![The Companion window with meme resting on a sunlit window seat, play controls and her daily activity](docs/images/companion.jpg)

## Install on your Mac

You need an **Apple Silicon Mac** running **macOS Ventura 13 or later**. To check, open the Apple menu and choose **About This Mac**. The chip name should begin with Apple M.

1. Download the **arm64.dmg** file from [GitHub Releases](https://github.com/alenjosesr/meme/releases).
2. Double-click the disk image. Drag **meme.app** onto the **Applications** folder inside it.
3. Eject the disk image and open **meme** from Applications.
4. Open **Collection** to pick a companion. Close the main window when you’re ready to work. Your companion keeps roaming, and the paw in the menu bar brings the controls back.

**First launch.** Version 1.6.2 is ad-hoc signed and has not been notarized by Apple. If macOS says it cannot verify the developer, first check that your download came from this repository’s release. If you trust it, follow Apple’s **Open Anyway** instructions in **System Settings → Privacy & Security**. [Apple’s guide to opening downloaded apps](https://support.apple.com/en-us/102445)

## Pick your desk companion

All 13 companions use illustrated artwork. Choose one in **Collection**, then press **⌘T** to see its signature move. Your choice is remembered the next time you open the app.

| Collection | Companions |
| --- | --- |
| Animals | meme the tabby, Biscuit the corgi, Clover the rabbit, Ember the fox |
| Heroes | Baby Groot, Iron Man, Spider-Man |
| Vehicles | Cherry the roadster, Pip the plane, Skipper the tugboat, Apex the Formula 1 car |
| Space | Nova the spaceship, Relay the satellite |

![The Collection picker showing illustrated animals, heroes and vehicles](docs/images/collection.jpg)

## While you work

- **Play across displays.** Drag your companion, call it to the pointer, or toss a ball and watch it chase. Nova flies high across the screen, Clover double-hops and Apex takes a hairpin. Pin your companion to one monitor whenever you like.
- **Take an eye break.** Pick an interval from 1–180 minutes. The default is 20 minutes. Choose **Start** for a 20-second break, **Snooze 5 min**, or **Skip** directly in the bubble.
- **Set your own reminders.** Add water, stretching, posture or breathing reminders, or write one in chat. Try “remind me to stretch every 45 minutes” or “remind me in 10 minutes to check the oven.”
- **Settle into focus.** Choose a 15-, 25-, 50- or 90-minute session. Your companion settles down, the menu bar shows the time left, and you can pause reminders until the session ends.
- **Chat and care.** Click your companion to chat. Try “tell me a joke” or “play ball.” Replies are scripted locally, with optional spoken replies. Treats, play and breaks contribute to the happiness hearts and daily activity journal.
- **Make it comfortable.** Adjust size, chattiness, quiet mode, launch at login, and whether your companion stays visible with Show Desktop. Your settings and journal stay on your Mac. The app works offline.

<p><img src="docs/images/eye-break.png" alt="The actual desktop eye-break bubble offering Start, Snooze 5 min and Skip" width="325"></p>

## Keyboard shortcuts

With meme active, press **⌘B** to toss a ball, **⌘J** to call your companion, **⌘T** for its signature move, or **⌘,** for Settings. **⌘1** through **⌘5** open Companion, Chat, Focus, Reminders and Settings respectively. Quit from the paw menu or with **⌘Q**.

## Build from source

Open `meme.xcodeproj` in Xcode, select the **meme** scheme and **My Mac**, then press **⌘R**. Alternatively, use a Mac with the Xcode Command Line Tools installed and run these commands from the repository root.

```sh
./build.sh
open build/meme.app
```

To exercise the app’s built-in checks in a logged-in desktop session, run:

```sh
./build/meme.app/Contents/MacOS/meme --smoke-test
```

To package a fresh disk image on Apple Silicon, run `./Tools/package-dmg.sh`. It writes the versioned DMG and its SHA-256 checksum to `build/`.

### Publish a release

Tagged releases use Developer ID signing, hardened runtime, secure timestamps, and Apple notarization. The workflow staples tickets to both the app and its DMG, verifies Gatekeeper assessments, and computes the checksum of the final download.

#### One-time Apple and GitHub setup

1. Enroll in the Apple Developer Program or use your existing membership. Find the **Team ID** in your developer account’s membership details. [Apple enrollment](https://developer.apple.com/programs/enroll/)
2. As the team’s Account Holder, create a **Developer ID Application** certificate in Xcode → Settings → Accounts → Manage Certificates, or use Certificates, Identifiers & Profiles. In Keychain Access → My Certificates, export that identity **with its private key** as a password-protected `.p12`. [Apple certificate guide](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/)
3. With two-factor authentication enabled, generate an **app-specific password** for meme releases under your Apple Account’s Sign-In and Security settings. [Apple instructions](https://support.apple.com/en-us/102654)
4. Add these repository secrets under **Settings → Secrets and variables → Actions**. Enter secret values directly in GitHub or through the GitHub CLI.

| GitHub secret | Value |
| --- | --- |
| `APPLE_CERTIFICATE_BASE64` | Base64 of the exported signing identity. On macOS, upload directly with `base64 -i "/path/to/DeveloperID.p12" \| gh secret set APPLE_CERTIFICATE_BASE64 --repo alenjosesr/meme`. |
| `APPLE_CERTIFICATE_PASSWORD` | Password chosen during the .p12 export |
| `APPLE_ID` | Apple Account email for the developer team |
| `APPLE_TEAM_ID` | The team’s 10-character identifier |
| `APPLE_APP_SPECIFIC_PASSWORD` | The app-specific password generated in step 3 |

Run **Actions → Apple Silicon release → Run workflow** with **Sign with Developer ID and submit to Apple** checked for a full rehearsal. Clearing that checkbox runs a credential-free packaging check. Both manual modes stop before publication.

After the signed rehearsal passes, update the version and build number in `Info.plist`, commit, and push a matching new version tag (for example, `v1.6.3`). Tagged runs require successful signing, notarization, and verification before uploading the installer and checksum to GitHub Releases.

## License

You can install meme and privately modify it for your own use, including on your work desktop. Please share the official download link with friends. Redistributing copies, selling a modified version, or bundling meme with another product requires prior written permission from Alen Joses R. Third-party characters and marks are excluded from the grant. [Read the personal-use license](LICENSE.txt).
