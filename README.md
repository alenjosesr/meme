# meme for macOS 🐾

<p>
  <img alt="Version 2.2" src="https://img.shields.io/badge/version-2.2-7a9e7e">
  <img alt="macOS 13 or later" src="https://img.shields.io/badge/macOS-13%2B-black?logo=apple">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple%20Silicon-arm64-555">
  <img alt="Apple Intelligence, on device" src="https://img.shields.io/badge/Apple%20Intelligence-on%20device-8a63d2">
  <img alt="No accounts, no tracking" src="https://img.shields.io/badge/privacy-stays%20on%20your%20Mac-2e7d32">
</p>

A little illustrated cat who walks across your monitors, chases a ball, and occasionally judges your tab count. She keeps you focused, remembers your day, dances when your music plays, and now chats with a real brain that runs entirely on your Mac.

[![Animated demo of meme walking across the desktop, offering an eye break, and switching to Nova for a flight](docs/images/meme-demo.webp)](docs/images/meme-demo.mp4)

[Watch the full demo (22 seconds, MP4)](docs/images/meme-demo.mp4)

**[Download for Apple Silicon](https://github.com/alenjosesr/meme/releases/latest)** · [What's new](#whats-new-in-22) · [Installation](#install-on-your-mac) · [Build from source](#build-from-source)

![The Companion page in Liquid Glass: meme on the sunlit window seat with her name, her last words and a floating bar of care buttons, over the blurred painting](docs/images/glass-companion.png)

## What's new in 2.2

- **She sits on your windows.** When the front window leaves room above it, she hops up, strolls along the top edge and settles. Nudge the window and she rides along. Move or close it and she tumbles off and lands on her feet. Choose **Sit on my window** in the paw menu, or drop her just above a window, to put her there yourself.
- **Laser pointer.** Hold ⌥⌘ and move the pointer. A red dot follows it, and she sprints after it and leaps when it's close.
- **Your week together.** A card on the Companion page sums up last week: focus, breaks, reminders, catches and treats, your focus day by day, and her best dream.
- **She feels your Mac.** She says something when your Mac runs hot or the battery drops to 20%. Once, not all day.
- **Each has a switch.** Sitting on windows, the laser and the Mac reactions can be turned off in Settings, under On your desktop.

### Also new since 2.1.1

- **Everything lines up.** Every page shares one column, so edges no longer jump as you move between pages. Collection always shows four companions to a row.
- **Fits a small window.** The Companion scene shrinks with the window, so the care buttons stay in view. Last night's dream is one line until you press **Read**.
- **What she really said.** The bubble on the Companion page shows her latest words from your desktop, and goes away after 10 minutes.
- **Switch from the name tag.** Click her name for a menu of all 13 companions.
- **Straight answers about your day.** Ask "What's coming up?" or "What time do I usually start?" in Chat and the answer comes from your own reminders and routine.
- **Chat suggestions under More.** Suggestions that don't fit are in a **More** menu instead of cut off at the edge.
- **VoiceOver.** Switches in Settings have names, and decorative icons are skipped.

## What's new in 2.1.1

- **Typing dots in Chat.** While she writes a reply, three dots bounce in a glass bubble, like Messages.
- **Her profile.** Chat shows a line about who she is, how happy she is, the treats she has left today and how many chats you've had. In a narrow window it sits at the top of the conversation; in a wide one it's in the side panel. The Companion scene shows her happiness and treats beside her mood.
- **Speech that wraps.** On your desktop, long lines break into a short, even block instead of one long strip.
- **Any focus length.** Next to 15, 25, 50 and 90 minutes, **Custom** takes anything from 5 minutes to 3 hours, and the length you choose is remembered. In chat, "focus for 40 minutes" works too.
- **Hear about new versions.** Once a day meme checks GitHub for a newer release. When there is one, a banner on the Companion page offers **Download**, your companion mentions it once on the desktop, and the paw menu gets a **Download** item. Turn it off in Settings.
- **Fixes.** The app no longer crashes when VoiceOver reads a long chat, and the guarded-treat card on Focus no longer breaks apart in a narrow window.

## What's new in 2.1

My Companion now looks out through meme's window seat. The painting fills the whole window, blurred, and every panel floats over it as glass: the sidebar, her name tag and speech bubble, the care bar, chat bubbles and the focus timer.

<table>
  <tr>
    <td><img alt="Focus in Liquid Glass: a 25:00 timer inside a clear glass lens over the garden, meme asleep on the sill and a card about the guarded cookie" src="docs/images/glass-focus.png"></td>
    <td><img alt="Chat in Liquid Glass: meme's message in a glass bubble over the window seat, suggestion pills and a glass message field" src="docs/images/glass-chat.png"></td>
  </tr>
</table>

- **Focus** puts the countdown in a clear glass lens, with her napping on the sill beside it and the guarded treat on the other side.
- **Chat** sits right on the painting. Her messages are glass, yours are deep green, and a wide window adds a panel showing who you're talking to and what they can do.
- **Companion** shows what she last said, today's numbers in one strip, and what she has learned beside what's coming up.

> [!TIP]
> On macOS 26 this is Apple's Liquid Glass. On macOS 13 to 15 the same layout uses a frosted material instead.

## What's new in 2.0

| | Feature | What it does |
| :---: | --- | --- |
| 🧠 | **[Chat with a real brain](#chat-with-a-real-brain)** | Apple's on-device model writes her replies in her own personality. She can set reminders, run focus and play, and she only says she did something after she actually did it. |
| 🌙 | **[She remembers your day](#she-remembers-your-day)** | Dreams written from yesterday, your usual working hours, and a favourite focus spot, all listed in one place with **Forget** buttons. |
| ⏰ | **Clock-time reminders** | "remind me at 3 pm to call mom" or "remind me every day at 9am to stretch". Drop text on her to make a note. |
| 🍪 | **[Guard the treat](#guard-the-treat)** | During focus she guards a treat on your desk. Switch to a distracting app and she takes a bite. |
| 🎵 | **[Dances to your music](#good-manners-and-a-good-groove)** | When Music or Spotify plays she stays put, bops on the beat and sends up notes. |
| 🙈 | **Good manners** | She hides during video calls and steps off any display showing a full-screen app. |
| 🎭 | **13 personalities** | Every companion has its own voice, jokes, treat and trail. Biscuit chases bones and leaves paw prints; Nova runs on star fuel and leaves sparkles. |

> [!NOTE]
> Smarter chat needs a Mac with **Apple Intelligence** turned on (macOS 26 or later). On any other Mac, meme runs exactly as before with her scripted replies. Everything else works on **macOS 13 Ventura and later**.

## Chat with a real brain

![Chat in the My Companion window: meme answers with today's real numbers, sets a reminder and confirms it, with "Apple Intelligence, on this Mac" under the message field](docs/images/chat.png)

Ask her anything. She knows what you did today, and each companion answers in its own voice. The same five questions get a dry, cat-like shrug from meme, mission control from Nova and road talk from Cherry.

She can also act on what you say:

| You say | She does |
| --- | --- |
| "remind me to drink water every hour" | Saves the reminder and confirms the saved value: *"Got it. Every 1 hr: drink water."* |
| "let's focus for 50 minutes" · "pause the timer" · "ok resume" | Starts, pauses or resumes a focus session |
| "want to play fetch?" · "have a treat" · "come over here" | Plays ball, takes the treat, walks over |
| "go take a nap" · "be quiet for a while" | Naps, or stops talking |
| "remember this spot for focus" | Saves where she sits during focus |
| "what did we do today?" · "how many eye breaks did I take?" | Answers from today's journal, with the real numbers |

<details>
<summary><b>How she stays honest</b></summary>

<br>

```mermaid
flowchart LR
    A[You type] --> B{Clear reminder<br>or reminder question?}
    B -- yes --> S[Handled by meme's own parser]
    B -- no --> M[On-device model<br>picks an action + a reply]
    M --> G{Guardrails}
    G -- action asked for --> R[meme does it, then confirms<br>with what was actually saved]
    G -- just talking --> T[Model's reply, max 2 sentences]
    G -- invented, repeated<br>or claims an action --> F[Scripted reply]
    M -. fails or takes over 8 s .-> F
```

- **The model never confirms an action itself.** It only suggests one. meme runs it, then speaks her own confirmation from the saved value.
- **No invented reminders.** A reminder the model writes is kept only if its words come from what you typed.
- **Every action needs a word that asks for it.** "I'm stressed" never starts a focus session, and "tell me a joke" never throws the ball.
- **It only sees what it needs:** today's journal, the focus timer, your reminders and what she has learned. Nothing leaves your Mac.
- **There's always a fallback.** If the model is missing, switched off, slow or fails, the scripted replies answer instead.

</details>

**Tested on a real Mac with the real model:**

| Check | Result |
| --- | --- |
| 30-line chat script: correct action | **30 / 30** |
| Actions she claimed but didn't do | **0** |
| Average reply time | about **1.6 s** |
| Fallback when the model fails or is off | Scripted replies; all scripted checks pass |
| Dreams written by the model that kept the real numbers | 11 / 13 companions; the other 2 used the template |

You can turn it off any time in **Settings → Chat**:

![Settings: "Smarter chat with Apple Intelligence" and "Learn my daily rhythm" toggles](docs/images/settings-chat.png)

## She remembers your day

- **Dream diary.** The morning after a day together, she writes a dream about it, for example *"I dreamed we finished 50 minutes of focus and took 3 eye breaks, then napped in a sunbeam the size of a city."* With Apple Intelligence the model writes it, and the template is kept if the model changes a number. Past dreams are on the Companion page.
- **Your daily rhythm.** After five days she knows your usual hours. She greets you in the morning, yawns near your usual stop, and nudges you once if you're working late. Settings shows a graph of your typical day. You can turn it off or reset it.
- **Focus spot.** Drag her somewhere during a focus session and she asks *"My focus spot?"* Choose **Remember** and she walks back there at the start of every session. If that display isn't connected, she picks a corner of the current one.

Everything she has learned is on the Companion page, each item with a **Forget** button:

![The "What meme has learned" card listing the focus spot, your day and the dream diary, with Forget buttons](docs/images/learned.png)

## Guard the treat

When a focus session starts, your companion sets a treat beside it: a cookie for meme, a bone for Biscuit, a carrot for Clover, fuel for Cherry. Mark apps as distracting on the **Focus** page. Opening one costs a bite, at most one a minute, and three bites finish the treat. Finish the session with the treat whole and you share it. Each companion says something different when it bites.

## Good manners and a good groove

<img align="right" width="230" src="docs/images/dance.png" alt="meme dancing on the beat with music notes floating up, saying “This one’s a bop.”">

- **Calls.** While your camera is on, she hides completely and holds her reminders. Afterwards: *"Was that a meeting? I hid. You're welcome."*
- **Full-screen apps.** She steps off any display showing a full-screen app, and hides if every display is busy.
- **Music.** When Music or Spotify plays, she stays where she is and dances: she bops on the beat, switches poses and sends up 🎵 notes. Dragging her, the ball, a reminder or the music stopping ends the dance at once.
- **Trails.** She leaves a fading trail behind her: paw prints, leaves, webs, tire tracks, a wake or sparkles, depending on the companion.

<br clear="right">

## Install on your Mac

You need an **Apple Silicon Mac** running **macOS Ventura 13 or later**. To check, open the Apple menu and choose **About This Mac**. The chip name should begin with Apple M.

1. Download the **arm64.dmg** file from [GitHub Releases](https://github.com/alenjosesr/meme/releases).
2. Double-click the disk image. Drag **meme.app** onto the **Applications** folder inside it.
3. Eject the disk image and open **meme** from Applications.

> [!TIP]
> For smarter chat, turn on **Apple Intelligence** in **System Settings → Apple Intelligence & Siri**. meme picks it up automatically. **Settings → Chat** in meme shows whether it's ready.

**If macOS says Apple could not verify meme**, use these steps for a copy you trust from this repository’s releases.

1. Click **Done** in the warning.
2. Open **Apple menu  → System Settings → Privacy & Security**.
3. Scroll down to **Security**, find the message about **meme**, and click **Open Anyway**.
4. Confirm **Open** or **Open Anyway** and authenticate if prompted. Your Mac remembers this choice for this copy of meme.

If the button is missing, try opening **meme** from **Applications** again, then return to **Privacy & Security**. A managed work or school Mac may require your administrator’s approval. [Apple’s first-launch guide](https://support.apple.com/en-us/102445)

Once meme opens, choose a companion in **Collection**. You can close the main window and bring the controls back with the paw in the menu bar.

## Pick your desk companion

All 13 companions use illustrated artwork, and each has its own personality, treat and trail. Choose one in **Collection**, then press **⌘T** to see its signature move. Your choice is remembered the next time you open the app.

| Collection | Companions |
| --- | --- |
| Animals | meme the tabby, Biscuit the corgi, Clover the rabbit, Ember the fox |
| Heroes | Baby Groot, Iron Man, Spider-Man |
| Vehicles | Cherry the roadster, Pip the plane, Skipper the tugboat, Apex the Formula 1 car |
| Space | Nova the spaceship, Relay the satellite |

![The Collection picker showing illustrated animals, heroes and vehicles](docs/images/collection.jpg)

## Everyday care

- **Play across displays.** Drag your companion, call it to the pointer, or toss a ball and watch it chase. Nova flies high across the screen, Clover double-hops and Apex takes a hairpin. Pin your companion to one monitor whenever you like.
- **Take an eye break.** Pick an interval from 1–180 minutes. The default is 20 minutes. Choose **Start** for a 20-second break, **Snooze 5 min**, or **Skip** directly in the bubble.
- **Set your own reminders.** Add water, stretching, posture or breathing reminders, or write one in chat: "remind me to stretch every 45 minutes", "remind me in 10 minutes to check the oven", "remind me at 3 pm to call mom", "remind me every day at 9am to plan my day". Drag text onto your companion to turn it into a note.
- **Settle into focus.** Choose a 15-, 25-, 50- or 90-minute session. Your companion settles down, the menu bar shows the time left, and you can pause reminders until the session ends.
- **Happiness and journal.** Treats, play, chats and breaks fill the happiness hearts and the daily activity journal.
- **Make it comfortable.** Adjust size, chattiness, quiet mode, spoken replies, launch at login, and whether your companion stays visible with Show Desktop.

<p><img src="docs/images/eye-break.png" alt="The actual desktop eye-break bubble offering Start, Snooze 5 min and Skip" width="325"></p>

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| **⌘B** | Toss a ball |
| **⌘J** | Call your companion |
| **⌘T** | Signature move |
| **⌘1** – **⌘6** | Companion, Collection, Chat, Focus, Reminders, Settings |
| **⌘,** | Settings |
| **⌘Q** | Quit (or use the paw menu) |

## Your privacy

> [!IMPORTANT]
> meme has no accounts, no servers and no analytics. Your journal, reminders, dreams, rhythm and chat stay in your Mac's preferences. Smarter chat uses Apple's **on-device** model, so your messages never leave the Mac. Camera detection only checks *whether* a camera is in use; meme never sees the picture.
>
> The one network request is the update check: once a day meme asks GitHub for the newest version number (`api.github.com/repos/alenjosesr/meme/releases/latest`), with no cookies and nothing about you. Turn it off in **Settings → About → Check for updates**.

To sit on a window, meme reads where windows are and how big they are. It never reads their titles or contents. The laser checks only whether ⌥ and ⌘ are held, not what you type.

## Build from source

Open `meme.xcodeproj` in Xcode, select the **meme** scheme and **My Mac**, then press **⌘R**. Alternatively, use a Mac with the Xcode Command Line Tools installed and run these commands from the repository root.

```sh
./build.sh
open build/meme.app
```

To run the app’s built-in checks in a logged-in desktop session:

```sh
./build/meme.app/Contents/MacOS/meme --smoke-test
```

To score the on-device model on a Mac with Apple Intelligence (the 30-line chat script, a personality check for three companions, and a dream for every companion), run:

```sh
./build/meme.app/Contents/MacOS/meme --brain-eval
```

Both checks use a temporary preferences domain, so they don't touch your companion, journal or reminders. FoundationModels is weakly linked, so the same build still opens on macOS 13.

To package a fresh disk image on Apple Silicon, run `./Tools/package-dmg.sh`. It writes the versioned DMG and its SHA-256 checksum to `build/`.

<details>
<summary><b>Publish a release</b></summary>

<br>

The default release is an ad-hoc signed Apple Silicon DMG. It works without an Apple Developer Program membership or Apple credentials. Update the version and build number in `Info.plist`, commit the change, and push a matching new tag (for example, `v2.0.1`). GitHub Actions verifies the app signature, architecture, and checksum before publishing the DMG and SHA-256 file.

To rehearse the free build, select **Actions → Apple Silicon release → Run workflow** and leave the notarization box unchecked. Manual runs verify the installer without publishing a release.

#### Optional Apple notarization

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

Test the credentials under **Actions → Apple Silicon release → Run workflow** by checking **Sign with Developer ID and submit to Apple**. After a successful rehearsal, set the Actions repository **variable** `MEME_NOTARIZE_RELEASES` to `true` to enable notarization for future tags. Tagged runs in this mode require successful Apple notarization and Gatekeeper verification before publishing. Remove the variable to return to free ad-hoc releases.

</details>

### Use your own artwork

Give any companion except meme your own pictures, on your Mac only:

```sh
Tools/use-artwork.sh fox standing.png waving.png running.png landing.png
```

Use one to four PNGs with a transparent background, facing right. They go to `~/Library/Application Support/meme/Art`, never into the app or a download. `Tools/use-artwork.sh fox --remove` brings the built-in pictures back. Use only pictures you have the right to use.

## Release history

<details>
<summary><b>2.2</b>: windows, a laser pointer and your week</summary>

<br>

She sits on your windows and tumbles off when they move, chases a laser dot while you hold ⌥⌘, sums up your week, and notices when your Mac is hot or low on battery. Pages line up, the Companion scene fits a small window, her speech bubble shows her latest words, the name tag is a companion menu, and Chat answers schedule questions from saved facts.
</details>

<details>
<summary><b>2.1.1</b>: typing dots, profiles and custom focus</summary>

<br>

Chat shows typing dots and the companion's profile, desktop speech wraps into an even block, focus takes any length from 5 minutes to 3 hours, and meme tells you when a newer version is on GitHub. Fixes a crash when VoiceOver reads a long chat and the treat card on Focus in a narrow window. Found by the UI audit in `docs/UI-AUDIT-2.1.md`.
</details>

<details>
<summary><b>2.1</b>: Liquid Glass</summary>

<br>

The My Companion window was redesigned around meme's window seat, with Liquid Glass panels on macOS 26 and frosted ones on earlier versions. Companion, Chat, Focus and Collection were rebuilt; Reminders and Settings now show the window seat behind their forms.
</details>

<details>
<summary><b>2.0.1</b>: she really dances now</summary>

<br>

Music detection always worked, but the old "dance" was a single 1.3-second hop that looked like her normal walking. Now she stays put while music plays and does a 4-second routine on the beat, with floating notes.
</details>

<details>
<summary><b>2.0</b>: a real brain on your Mac</summary>

<br>

- On-device chat with Apple Intelligence, a personality for each of the 13 companions, and actions from chat: reminders, focus, ball, treat, nap, come here, quiet, focus spot.
- Guardrails so she never claims an action she didn't take, with a scripted fallback for every failure.
- Dreams written by the model, checked against the real numbers.
- "every hour" and "every half hour" work in reminders; "what reminders do I have?" lists them.
</details>

<details>
<summary><b>1.9</b>: she remembers your day</summary>

<br>

Dream diary, daily rhythm learning with a graph in Settings, focus spot, clock-time and daily reminders, dropping text onto your companion, and the "What meme has learned" card with Forget buttons.
</details>

<details>
<summary><b>1.8</b>: focus, manners and personas</summary>

<br>

Guard the treat during focus, hiding during calls and full-screen apps, trails, reacting to music, and a full set of lines, jokes and a treat for every companion.
</details>

<details>
<summary><b>1.7</b>: trust fixes</summary>

<br>

Chat focus commands do exactly what they say, reminders confirm what was saved, break messages use your companion's name, "Coming up" shows what's next first, and chat keeps your scroll position. 1.7.1 added Collection to the Go menu (⌘1–⌘6).
</details>

## License

You can install meme and privately modify it for your own use, including on your work desktop. Please share the official download link with friends. Redistributing copies, selling a modified version, or bundling meme with another product requires prior written permission from Alen Joses R. Third-party characters and marks are excluded from the grant. [Read the personal-use license](LICENSE.txt).
