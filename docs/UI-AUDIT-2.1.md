# meme 2.1 UI audit and fix plan

December 10, 2026. Tested the installed 2.1 (build 16) in the real My Companion window, from a user's point of view.

## Status after 2.1.2 (December 16, 2026)

| Finding | Status |
| --- | --- |
| 1. VoiceOver crash in a long chat | Fixed. 14 more messages and reads of every page, no crash |
| 2. Mood and Today numbers missing | Not a bug. The audit tool hid labelled groups; they are there (as `AXUnknown` with a description) |
| 3. Treat card breaks in a narrow window | Fixed. Becomes a capsule at the top of the scene |
| 4. Message field has no name | Fixed. Each chat line is also read once |
| 8. Suggestions cut off | Fixed in 2.1.2. The rest are under More |
| 9. Messages slide under the status line | Top edge now fades |
| 5. Different widths on each page | Fixed in 2.1.2, with one limit: macOS caps a grouped Form at 704 pt, so on a wide window Reminders and Settings are narrower, centered on the same line |
| 6. Care buttons below the fold | Fixed in 2.1.2 |
| 7. Stale words in the bubble | Fixed in 2.1.2 |
| 10. Name tag promises a menu | Fixed in 2.1.2. It is one |
| 11. Repeated mood and treat status | Fixed in 2.1.2 |
| 19. Symbol names read aloud | Fixed in 2.1.2 |
| 20. Schedule questions dodged | Fixed in 2.1.2 |
| 12–18 | Still open, planned for the release after 2.2 |

The owner's own four, also in 2.1.1: typing dots in Chat, the profile from the mockup (personality line, happiness, treats left, chats today), desktop speech that wraps into an even block, and a custom focus length (5 minutes to 3 hours, remembered).

## How it was tested

Every page was driven through the macOS Accessibility API only: menu clicks, button presses and setting field values. Nothing typed on the keyboard and the pointer never moved. Screenshots were window captures. The inspector tool is saved as `Tools/UIAudit/ax.swift`.

| Dimension | Covered |
| --- | --- |
| Appearance | Dark (system setting) and Light (`--args -NSRequiresAquaSystemAppearance YES`) |
| Window size | Minimum 780×540, default 940×660, large 1412×867 (the largest that fit this screen) |
| Pages | Companion, Collection, Chat, Focus, Reminders, Settings, plus the sidebar hidden |
| Live states | Unread dream, focus running, a 20-message chat, Companion scrolled down |
| Accessibility | The full accessibility tree of each page, as VoiceOver would see it |

## Findings

**P0** means broken for someone. **P1** means every user sees it. **P2** is polish and consistency.

### P0: crashes and blocked users

**1. The app crashes when VoiceOver (or any accessibility client) reads a long chat.**
- **Reproduced twice:** after about 12 chat messages, the first read of the window's accessibility tree crashed meme (`EXC_BAD_ACCESS`, stack overflow).
- **Stack:** `AccessibilityNode.accessibilityLabel` recursing through AppKit's accessibility entry points.
- **Cause:** `ChatRow` puts `.accessibilityLabel` on the bubble `Group` (`Home.swift:889`), whose child is a glass, text-selectable `Text`. SwiftUI keeps re-resolving the child's label inside the parent's.
- **Fix, already verified on a scratch build:** make the whole row one element with `.accessibilityElement(children: .ignore)` and put the label on it. With that change, ten more messages and four full tree reads ran clean.
- New in 2.1. The 2.0.1 crash reports on this Mac are smoke-test assertions from development.

**2. ~~The mood capsule and the four Today numbers are missing from the accessibility tree.~~** Withdrawn: the audit tool skipped every `AXGroup`, including labelled ones. They show up as `AXUnknown` with their labels. The original note follows.
- On the Companion page these never appear in the tree, at any scroll position. Their place is taken by one empty group with an infinite frame.
- Both combine `.accessibilityElement(children: .ignore)` with `.glass` (`Home.swift:538` and `Stat` at `Home.swift:643`). The Focus timer uses `.combine` and is fine.
- **Fix:** use `.combine`, or apply the element and label before `.glass`. Then check with `ax dump` that "Feeling over the moon" and "0 Eye breaks today" appear.

**3. Focus: the treat card falls apart in a narrow window.**
- At the minimum size the card is about 75 pt wide, so its heading wraps mid-word ("Gu / ard / s / the / tre / at"). This happens in both appearances, idle and running.
- **Cause:** `min(210, side - 28)` (`Home.swift:957`). The lens takes the middle 270 pt, which leaves too little space beside it.
- **Fix:**
  - Below about 180 pt of side space, move the card out of the scene, either under the lens or as a row above the settings panel.
  - Scale the lens with the scene, between 200 and 270 pt.
  - Never give the card less than 170 pt.
- Evidence: `audit-2.1/focus-treat-card-780.jpg`, `audit-2.1/focus-running-780.jpg`.

**4. The chat message field has no accessible name, and each chat line is read twice.**
- The tree shows an unlabelled `AXTextField`. Each bubble exposes "meme: …" and then the same text again.
- **Fix:** add `.accessibilityLabel("Message \(name)")`. Finding 1's fix also removes the double reading.

### P1: layout and misalignment every user sees

**5. Each page uses a different content width and alignment.**
- **Companion:** the scene and Today strip stop at about 860 pt, but the panels below use an adaptive grid inside a 980 pt frame. On a wide window that grid makes three columns for two panels, so the right third is empty and the panels don't line up with the scene above (`Home.swift:562`).
- **Focus:** the settings panel is 560 pt wide and centred under an 860 pt scene, and the footnote is a centred capsule (`Home.swift:1079`).
- **Collection:** the tiles stay about 120 pt wide and leave half the window empty (`Home.swift:132`).
- **Fix: one layout rule for every page.**
  - Content column: maximum 860 pt, centred in the window, with everything inside it aligned to the leading edge.
  - Companion: panels in two `.flexible()` columns at 640 pt and above, one column below that.
  - Focus: the settings panel spans the full column.
  - Collection: `.flexible()` columns sized to fill the width.
- Evidence: `companion-wide.jpg`, `focus-wide.jpg`, `collection-wide.jpg`.

**6. Companion at the minimum size: the care buttons are below the fold.**
- With a dream showing, the 360 pt scene pushes Play, Treat and the rest off screen, so the page's main actions need scrolling (`Home.swift:518`).
- **Fix:**
  - Scale the scene with the window height, between 240 and 360 pt.
  - Make the dream card compact: one line with "Read" that expands, placed below the scene rather than above it.

  Evidence: `companion-780.jpg`.

**7. The Companion speech bubble shows stale words.**
- It always shows "Hey, human. Toss me a ball?", the greeting that opens the chat log on launch. It doesn't show what she last said on the desktop (`lastWords`, `Home.swift:506`).
- **Fix:** record her last desktop line, with its time, in `PetPortrait`. Show it in the bubble, and hide the bubble once it's more than about 10 minutes old.

**8. Chat suggestions are cut off with no hint that they scroll.**
- The row ends mid-word ("Remind me to s"). Most suggestions sit beyond the pane, where you can't see or reach them except by scrolling sideways.
- **Fix:** fade both edges with a gradient mask. Better, show three or four suggestions that fit, plus a "More" menu.

**9. Chat messages slide under the status capsule.**
- In a long chat, bubbles scroll up behind "Apple Intelligence, on this Mac" and collide with it, with no fade (`Home.swift:726`).
- **Fix:** add a soft fade at the top edge of the pane, or move the status line into the message field's trailing caption.

**10. The name tag's chevron promises a menu.**
- `chevron.up.chevron.down` reads as a pop-up, but clicking it jumps to the Collection page (`Home.swift:415`).
- **Fix:** make it a real menu of companions for quick switching, with "Show Collection" at the bottom.

**11. The same information appears twice on one screen.**
- **Mood:** the sidebar footer and the hero capsule both show it on Companion (`Home.swift:242`).
- **Treat status:** the scene card and the settings panel both show it on Focus.
- **Fix:** hide the sidebar mood while on Companion, and drop the status line from the settings panel while the card is visible.

### P2: polish and consistency

**12. The accent colour is split.**
- The sidebar selection, sidebar icons and the "Manage reminders…" link use system blue. Everything else uses fern and tabby.
- **Fix:** add an `AccentColor` (fern) in an asset catalog, built with `actool` in `build.sh` and added to the Xcode target, and set `NSAccentColorName`.

**13. Light Mode turns orange and loses contrast.**
- The blurred painting is mostly wooden sill, so glass panels look tan and the sage identity disappears.
- On Reminders and Settings, grey captions, "Add reminder" and the green "Sometimes" pop-up sit on a mid-tone backdrop with weak contrast.
- **Fix:**
  - Crop the backdrop to the garden (top alignment).
  - Add a light veil: about 25% white in Light Mode, 30% black in Dark Mode.
  - Check captions against 4.5:1.

  Evidence: `settings-light.jpg`.

**14. Reminders and Settings are the only pages without glass.**
- They are native grouped forms floating on the backdrop.
- **Fix:** keep them native, which is right for settings, but put them on the veiled, calmer backdrop from finding 13. Glass section backgrounds are an option for later.

**15. The disabled Pounce button doesn't say why.**
- During focus the signature button is faded with no tooltip or hint.
- **Fix:** `.help("Not during focus or a break")`, plus a matching accessibility hint.

**16. The rhythm graph looks broken with little data.**
- With one day learned it shows two thick bars at the far right and a dashed line.
- **Fix:** show "Still learning, 1 of 5 days" with a light placeholder until `Rhythm.minimumDays`, then the graph.

**17. The Focus scene shows whatever she's doing on the desktop.**
- She appears running or tiny on the sill.
- **Fix:** on Focus, use a resting pose: idle when ready, asleep during focus.

**18. Collection tiles change colour across the page.**
- Each tile is tinted by whatever part of the backdrop sits behind it, yellow at the top and orange at the bottom.
- **Fix:** give the tiles a neutral glass tint, or use the veil from finding 13.

**19. VoiceOver reads SF Symbol names aloud.**
- It announces "Scope Reticle", "Clear Night", "Show" and "Notifications" for decorative icons.
- **Fix:** add `.accessibilityHidden(true)` to decorative symbols in `LearnedRow`, `UpcomingRow` and `DreamCard`.

### Found along the way: chat answers

**20. "What's coming up" and "what time do I usually start" get dodged.**
- `asksForReminders` (`main.swift:1036`) needs the word "reminder", so the model got the question and answered with a joke about snacks.
- **Fix:** also match "coming up", "next", "schedule" and "today". Answer "when do I usually start or stop" from `Rhythm` deterministically, like the reminder list.

## Plan

### 2.1.1: safe for everyone (findings 1–4, 19)

1. Fix the chat row accessibility crash (1) and the hidden mood and Today elements (2). Label the message field and hide decorative symbols (4, 19).
2. Fix the Focus layout: scale the lens and move the treat card off the scene below 180 pt of side space (3).
3. Add a smoke check for the treat-card rule: a pure function from scene width to the card's layout, checked at 560, 700 and 860 pt.
4. Add `Tools/UIAudit` to the release checklist:
   - send 20 chat messages, then read the tree on every page and confirm meme stays alive
   - confirm the mood capsule, the Today numbers and the field label appear
5. Verify: Focus at 780, 940 and 1412 wide in both appearances, plus the full accessibility pass.

### 2.1.2: aligned and honest (findings 5–11)

1. Apply one content-column rule to all pages, and give Collection and Companion flexible grids (5).
2. Scale the Companion scene with the window height and add the compact dream card (6).
3. Show her real last words in the speech bubble, and hide them when stale (7).
4. Chat: fade the suggestions row and add "More", and add the top fade or move the status line (8, 9).
5. Turn the name tag into a quick-switch menu (10). Remove the duplicated mood and treat status (11).
6. Verify: the same matrix as this audit. Every page's leading edge and width must match the scene above it, at all three sizes.

### 2.2 polish (findings 12–18, 20)

1. Add the AccentColor asset to both build paths (12).
2. Crop the backdrop to the garden and add the veil. Check caption contrast in Light Mode (13, 14, 18).
3. Explain the disabled Pounce, add the graph's learning state, and use a resting pose on Focus (15, 16, 17).
4. Answer schedule questions without the model (20). Add the phrases to `--brain-eval`.

## Not covered by this audit

- **Keyboard only:** Tab order, focus rings, and Return in the chat field. I avoided keyboard automation while you might be typing. Check by hand, or run it when the Mac is idle.
- **A real VoiceOver session:** this audit read the same tree VoiceOver reads, but didn't listen to it.
- **System settings:** Reduce Transparency and Increase Contrast. Liquid Glass should adapt, but the fallback material needs checking.
- **macOS 13–15:** the frosted-glass fallback. No such Mac was available.
- **Other companions:** vehicle labels in the care bar ("Refuel", and long signatures such as "Engage warp drive" at the minimum width). I didn't switch your active companion.
- **The "Sweet dreams" button:** not pressed, because the dream on this Mac is real and unread.
