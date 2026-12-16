# meme roadmap

**Promise:** *A pet that keeps you focused, remembers your day, and can walk between Macs.*
Everything runs on this Mac. No accounts, no servers, no tracking.

Written December 9, 2026, against 1.6.2 (build 9).

## How features were prioritized

Each idea was scored 1–5 on three things, then ordered by score and by what it depends on.

- **Value:** does it make her feel smarter or more lovable, or make the app more useful every day?
- **Effort:** 5 means a day or less, 1 means weeks.
- **Risk:** 5 means proven on this Mac today, 1 means unproven or needs new permissions or accounts.

| Feature | Value | Effort | Risk | Total | Release |
|---|---|---|---|---|---|
| Fix the 5 known bugs | 5 | 5 | 5 | 15 | 1.7 |
| Guard the cookie | 5 | 4 | 5 | 14 | 1.8 |
| Stay out of calls and full screen | 5 | 4 | 5 | 14 | 1.8 |
| Paw prints | 3 | 5 | 5 | 13 | 1.8 |
| Dances to music | 3 | 4 | 4 | 11 | 1.8 |
| Dream diary (templates) | 5 | 4 | 5 | 14 | 1.9 |
| Learns your daily rhythm | 4 | 3 | 5 | 12 | 1.9 |
| Notes she delivers | 4 | 3 | 4 | 11 | 1.9 |
| Focus spot | 3 | 3 | 4 | 10 | 1.9 |
| On-device chat with actions | 5 | 2 | 4 | 11 | 2.0 |
| A personality for each companion | 4 | 3 | 4 | 11 | 2.0 |
| Liquid Glass redesign | 4 | 4 | 5 | 13 | 2.1 |
| Typing dots, profile, wrapping, custom focus | 4 | 4 | 5 | 13 | 2.1.1 |
| Aligned pages, real last words, name menu | 4 | 4 | 5 | 13 | 2.1.2 |
| Laser pointer | 3 | 4 | 5 | 12 | 2.2 |
| Weekly recap | 4 | 4 | 5 | 13 | 2.2 |
| Window perching | 5 | 2 | 4 | 11 | 2.2 |
| Hide and seek | 4 | 2 | 4 | 10 | Later |
| Siri, Shortcuts and Focus modes | 4 | 2 | 3 | 9 | Later |
| Walks onto another Mac | 5 | 1 | 3 | 9 | 2.3 |
| Stretch with me | 3 | 2 | 3 | 8 | Later |
| Time capsule | 3 | 4 | 5 | 12 | Later |
| Reflects your Mac's health | 3 | 4 | 5 | 12 | 2.2 |

The time capsule scores well but adds the least to the core promise, so it waits until a slow week.

## Feasibility already checked on this Mac (December 9, 2026)

On macOS 27.2.1 with Apple silicon, Xcode 27.2, each probe was a small throwaway program.

| What I need | Result |
|---|---|
| Apple's on-device language model (`FoundationModels`) | **Available.** The SDK has it and `SystemLanguageModel.default.availability` returned `available`. |
| Knowing when the camera is in use (`CoreMediaIO`) | **Works with no permission prompt.** It read the running state of both cameras. |
| Positions of other apps' windows (`CGWindowListCopyWindowInfo`) | **Works with no permission prompt.** It returned the front window's owner app and bounds. |
| Knowing which app is in front (`NSWorkspace`) | **Works with no permission prompt.** |
| Walking between Macs (`MultipeerConnectivity`) | It's in the SDK. Not tested yet, because it needs two Macs. |
| Siri and Shortcuts (`AppIntents`) | It's in the SDK, but it probably needs the Xcode build: `build.sh` uses plain `swiftc` and may not generate the metadata App Intents needs. Check this before planning 2.1. |

---

## 1.7 Make meme trustworthy

**Status: built December 9, 2026.** All five fixes are in, with smoke checks, and `build.sh`, the smoke test and `xcodebuild` all pass. Checked by hand in the real window the same day. 1.7.1 then added Collection to the Go menu and a bottom margin for chat.

Fix every place where she says one thing and does another. All five bugs were rechecked in the 1.6.2 source.

| Bug | Where | Fix |
|---|---|---|
| "Stop focus" starts a focus session | `main.swift:677` | Work out what the user wants: start, pause, resume or stop. If nothing is running, "stop focus" gets "No session running." |
| A 12-hour reminder is confirmed as 720 min but saved as 600 | `Care.swift:95`, `:105` | Validate before saving. Build the confirmation from the value actually saved. If the request is over the limit, say so. |
| Nova is called "meme" in the break status | `EyeBreaks.swift:97` | Use the active companion's name everywhere. |
| "Coming up" can hide the reminder that's due next | `Home.swift:395` | Sort by next due time, put overdue reminders first, and show "+N more". |
| Long chats stop following new messages | `Care.swift:286`, `Home.swift:469` | Scroll when the last message's ID changes. Don't jump if the user has scrolled up to read. |

**How to validate:**
- Add one smoke-test check per bug, so it can't come back:
  - "stop focus" when idle starts nothing;
  - "every 12 hours" is either rejected or confirmed with the value saved;
  - with Nova active, the break status says "Nova";
  - a one-time note due in 1 minute appears first even with 5 recurring reminders;
  - message 201 still scrolls into view.
- Run `./build.sh`, the `--smoke-test` run and `xcodebuild` (all must pass).
- Also check by hand: type each command into Chat in the real window.

**Done when:** all smoke checks pass, and none of the five can be reproduced by hand.

---

## 1.8 Focus with stakes, plus good manners

**Status: built and installed December 9, 2026.** Every companion performs these features in character, using its own persona from `Persona.swift`. Smoke checks, `build.sh` and `xcodebuild` all pass. Tested in the real window: a bite on switching to a distracting app, the Focus page status, paw-print trails, a music reaction and the Settings page.
- Changes from the plan below: the treat resets each session instead of staying half-eaten, she doesn't nap after silence, and the guard is on by default but does nothing until you add a distracting app.
- Tested with a real camera: opening Photo Booth hid her within seconds, and quitting it brought her back with "Was that a meeting? I hid. You’re welcome." A real full-screen app is still only simulated in the smoke test.
- Still open: the week of daily use that decides whether the cookie stays on.

This release proves she's useful every day and never embarrassing.

1. **Guard the cookie.** When focus starts, a cookie appears beside her. If you switch to an app you've marked as distracting, she takes a bite, with a short cooldown between bites so one quick check doesn't destroy it. If the cookie survives the whole session, you both eat it: it counts as a treat and raises her happiness. A half-eaten cookie stays until the next session. The list of distracting apps lives in Settings → Focus and is empty by default, with a few suggestions. It's off until you turn it on.
2. **Stay out of calls and full screen.** While any camera is running, or a full-screen app is in front, she walks to the nearest corner and sits still. She's quiet, doesn't roam and shows no bubbles, and anything due waits until afterwards. Settings has a single toggle for this, on by default.
3. **Paw prints.** Faint prints fade out behind her over 3 seconds as she walks. Settings has a toggle.
4. **Dances to music.** When Music or Spotify starts playing she bobs her head, and she naps after 10 minutes of silence. This uses the play/pause notices both apps already broadcast.

**How to validate:**
- Smoke test, using simulated inputs:
  - a fake front-app change to a distracting app costs exactly one bite, and the cooldown is respected;
  - an intact cookie at the end of the session gives a treat and +joy;
  - a fake "camera on" or "full screen" signal sets `held = true` and stops roaming, and the signal ending releases her.
- By hand:
  - join a FaceTime call with yourself and check she tucks away and pops back after you hang up;
  - watch a full-screen video and check she stays out of it;
  - play music in Music and check she dances.
- **Live with it for one week** and note in the journal:
  - Did the cookie change how often you switched apps?
  - Did she ever show up during a call or a full-screen video? That has to be **zero**.

**Done when:** she was never seen during a call or full-screen video for a week, and you still want the cookie turned on at the end of the week.

---

## 1.9 She remembers your day

**Status: built and installed December 9, 2026.** Every line is in each companion's own voice (`MemoryVoices.swift`). Smoke checks, `build.sh` and `xcodebuild` all pass. Tested in the real window: clock and daily reminders from chat, the focus-spot question after a drag, Remember, her walking back to the same spot on the next session, the "What meme has learned" card and its Forget button, and the Settings "Your day" section. Not yet seen in the real window: a dream card (needs a real finished day) and dropping text on her. Differences from the plan below:
- The dream is written the first time you're active the next day, not only after an overnight nap, and she announces it in a bubble.
- Dropping text on her opens Chat with "remind me in 30 minutes to …" ready to edit and send, rather than picking a time by itself.
- To change the focus spot, drag her again during focus; the card has Forget, not a separate Change button.
- The smoke test checks the 3:30 PM note's due time and that a daily reminder moves to tomorrow when done; it doesn't run the clock forward to watch it fire.

This release builds the feeling that she knows you.

1. **Dream diary.** On mornings after she napped overnight, the first time you open My Companion shows a dream card. The dream is written from yesterday's journal using templates, for example *"I dreamed we finished 3 focus sessions and ate tuna on the moon."* It's skipped if yesterday was empty. Past dreams are listed on the Companion page.
2. **Your daily rhythm.** She records which hours you're active, over a rolling 14 days, and only after 5 days of data does she act on it:
   - a greeting near your usual start;
   - yawning near your usual stop;
   - "You're past your usual stop time" at most once a day.
   Settings shows a small graph of your typical day, with a Reset button.
3. **Notes she delivers.** Drag text onto her, or type "give me this at 3 pm", and she carries the note and drops it beside you at that time. This also adds clock-time reminders ("every day at 3 pm"), which have been on the wish list since 1.3.
4. **Focus spot.** Drag her somewhere during focus and she asks: *Remember this spot?* She returns there in later sessions. If that display is gone, she uses a visible corner. The Companion page lists what she has learned, with Change and Forget beside each item.

**How to validate:**
- Smoke test:
  - a fixed journal produces a dream that mentions those numbers;
  - 5 days of simulated activity produce the expected start and stop hours, and fewer than 5 days produce none;
  - a note set for 3 pm on the simulated clock fires at 3 pm;
  - the focus spot survives a relaunch, and falls back to a corner when its display is missing.
- **Live with it for two weeks:**
  - Count how many dreams you read, versus how many you skipped.
  - Were the rhythm greetings right at least 4 out of 5 times?
  - Did any of them feel creepy? If one did, cut it or tone it down.

**Done when:** you read the dream most mornings, the rhythm guesses match your real day, and you can see, change and delete everything she learned in one place.

---

## 2.0 A real brain on your Mac

**Status: built and installed December 9, 2026.** Smoke checks, `build.sh` and `xcodebuild` all pass. FoundationModels is weakly linked, so the app still opens on macOS 13 and uses scripted chat there. Results from `--brain-eval` on this Mac, with the real model:
- **30 of 30 correct actions** on the 30-line script. **0 claimed actions:** every reply that says something was done comes from the app after it actually did it. The model's own words are used only for conversation, and a conversation reply that claims an action is replaced with a scripted one. About 1.6 s per reply.
- **Fallback:** with the model failing, timing out (8 s), switched off in Settings or missing, chat uses the scripted replies and the 1.7 checks still pass. Checked by hand in the real window too.
- **Personalities:** meme, Nova and Cherry answering the same 5 prompts can be told apart: dry cat, mission control, road talk.
- **Dreams:** 11 of 13 companions wrote a model dream that kept the real numbers. The model call failed for Skipper and Iron Man in that run, so their template dreams were kept, as designed.

How it got there (each fix has a smoke check): the model invented reminder titles from the facts ("Stretch"), started focus when the user said "I'm stressed", went quiet on "good night", tossed the ball for "tell me a joke", copied its own earlier reply, and dodged "what reminders do I have?". Now a model reminder is kept only when its words come from what you typed. Every action needs a word that asks for it. Repeated replies fall back to scripted ones. Reminder-list questions are answered from the saved list.

Not done from this plan: **sounds** for each companion. Personalities are prompts plus the 1.8 lines; gestures are the existing animations.

1. **On-device chat.** Chat uses Apple's on-device model when it's available. If it isn't, or the model fails, she falls back to today's scripted replies, so chat never breaks.
2. **Chat that does things.** The model can call meme's existing actions:
   - add a reminder;
   - start or stop focus;
   - toss the ball, give a treat, nap;
   - save a learned preference such as a focus spot.
   Every action shows up in the same pages you already use, where it can be edited or undone.
3. **A personality for each companion.** Each of the 13 gets a short personality prompt plus its own sounds and gestures. That ends the shared tuna jokes.
4. **Dream diary 2.** Dreams are written by the model from the same journal facts, and fall back to the templates.

**Guardrails:**
- Replies are short, 1–2 sentences, so she isn't chatty.
- Anything that adds or deletes something is confirmed in her reply with the real saved value, which is the lesson from 1.7.
- The model only sees today's journal and her saved memories.

**How to validate:**
- Write a test script of 30 chat lines, for example "remind me to drink water every hour", "stop focus", "what did we do today?". Run it with the model and check each answer, scoring each line *correct action / correct words*. The target is at least 27 of 30 correct actions and **0** actions she claims to have done but didn't.
- Fallback test: force the model to be "unavailable" and check that scripted chat still passes the 1.7 checks.
- Personality check: give the same 5 prompts to meme, Nova and one vehicle. You should be able to tell them apart without seeing their names.

**Done when:** the 30-line script passes, fallback works, and chatting with her feels clearly better than the scripted replies.

---

## 2.1 Liquid Glass (shipped December 9, 2026)

Added after 2.0 at the owner's request, so the desktop tricks below moved to 2.2. My Companion now looks out through meme's window seat: the painting, blurred, fills the window behind every page, and panels, the care bar, chat bubbles and the focus timer float over it as glass. On macOS 26 that is the system's Liquid Glass; macOS 13–15 get a frosted material with a lit edge.

**Validated:** smoke test and both builds, then every page in the real window in Dark Mode. The design preview lives in a private Claude design canvas (Companion, Chat and Focus).

**Checked later (2.1.1):** Light Mode in the real window, and a long chat, which found the VoiceOver crash fixed in 2.1.1.

## 2.1.1 Polish from the UI audit (shipped December 10, 2026)

The audit in `docs/UI-AUDIT-2.1.md` found 20 gaps; the owner added four of their own. This release fixes the urgent ones and the owner's four:

- Typing dots while she writes a reply (owner).
- The profile from the design mockup: her personality line, happiness, treats left and chats today (owner).
- Desktop speech wraps into an even block (owner).
- Custom focus length, 5 minutes to 3 hours, remembered (owner).
- Update notice: a daily GitHub version check with a Companion banner, one desktop line per version and a paw-menu item, behind a Settings switch (owner).
- Crash when VoiceOver reads a long chat (audit 1), message field label (audit 4), treat card in a narrow window (audit 3), fades under the status line and at the ends of the suggestions (audit 8, 9).

**Validated:** smoke test (new checks for focus lengths, wrapping and bios) and both builds. In the real window, in Dark and Light Mode at 780, 940 and 1412 pt wide: the typing dots, the profile header and panel, a wrapped desktop bubble, the Custom popover setting 40 minutes, and 14 more chat messages followed by accessibility reads of every page with no crash.

## 2.1.2 Aligned and honest (built December 16, 2026)

Closes audit items 5–8, 10, 11, 19 and 20: one page column, a Companion scene that fits the minimum window, a one-line dream, her latest words, the name-tag menu, no repeated mood or treat status, **More** suggestions, quiet icons for VoiceOver, and schedule answers from saved facts.

**Validated:** smoke test, both builds, and 32 of 32 lines in `--brain-eval`. All six pages in the real window at 780, 940 and 1400 pt wide, in Dark and Light Mode, in a separate copy of the app (`Tools/UIAudit/ui.sh`).

**Next:** the audit's polish list (12–18).

---

## 2.2 Delight on your desktop (built December 16, 2026)

- **Window perching**, with a walk along the edge, small nudges ridden out, and a tumble when the window moves, closes or gets covered.
- **Laser pointer** on ⌥⌘.
- **Your week together**, a recap of the last calendar week.
- **Mac health**: one line when the Mac is hot or the battery reaches 20%.
- **Your own artwork**, kept on your Mac by `Tools/use-artwork.sh`.

**Validated:** smoke test and both builds. In the real window: climbing from across the display, strolling, a 10 pt nudge, a tumble, the dot and chase (`--laser-demo`), the recap with real history, and the new switches.

**Still to check by hand:** holding ⌥⌘ on a real keyboard, and daily use on a Mac where windows aren't full height. A full-height window has no room above it, so she stays on the floor.

**Moved to later:** hide and seek (builds on perching), and Siri, Shortcuts and Focus modes (needs the App Intents build check).

---

## Next: a second pet

Two companions at once: they chase each other, nap together and share the ball. The audit's polish list (12–18) goes with it.

---

## 2.3 She walks onto another Mac

Pair two Macs nearby. Pairing is opt-in, with a code shown on both screens. Then:
- Drag her off the edge of one screen and she walks onto the other Mac.
- A friend's pet can visit for a few minutes, the two play, and then it goes home.
- Each Mac's journal stays private: the only data sent is her position and animation.

**How to validate:**
- Two Macs on the same Wi-Fi.
- Do 20 crossings and check she is never lost or duplicated.
- Turn Wi-Fi off in the middle of a crossing and check she comes home.
- Unpair, and check the other Mac disappears from the list.

---

## Rules that apply to every release

- Keep the one-window rule from `CLAUDE.md`: every new setting goes on a page in My Companion.
- Everything new that she notices or learns can be seen and turned off in Settings.
- Each release adds smoke checks for its own features and keeps every older check passing.
- Both build paths must work: `build.sh` and `meme.xcodeproj`.
- Bump the version in `Info.plist`, update `README.md` and `CLAUDE.md`, then install and use it for at least a week before starting the next release.
