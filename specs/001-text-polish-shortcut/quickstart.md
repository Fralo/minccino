# Quickstart: Text Polish Shortcut

How to build, run, and verify the feature. Details of behaviour are in
[contracts/user-interface.md](./contracts/user-interface.md),
[contracts/agent-invocation.md](./contracts/agent-invocation.md), and
[data-model.md](./data-model.md).

## Prerequisites

- macOS 14 or later (verified only on macOS 27.2)
- Xcode 27 or later, selected as the active developer directory:
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`
- Signed in to Xcode with an Apple ID (Settings → Accounts), so a development certificate
  exists. Without one the app still builds with ad-hoc signing, but macOS asks for
  Accessibility access again after every rebuild.
- Claude Code installed and signed in: `echo hello | claude -p` prints a reply in Terminal

## Build and test

```sh
swift test                                   # automated tests for MinccinoCore
cp Config/Local.xcconfig.example Config/Local.xcconfig   # once; then set your team id
xcodebuild -scheme Minccino -configuration Debug build
```

Or open `Minccino.xcodeproj` in Xcode and press Run.

Expected: tests pass; an icon appears in the menu bar; no Dock icon and no window.

## Automated coverage

`swift test` covers, with fakes in place of the system: every row of the outcome table in the
data model, clipboard restoration on each path, the single-action rule, target matching,
request composition, agent result mapping, and prompt validation. Shortcut validation is done
by the recorder control and is checked manually below.

## Manual verification

These need the real system and cannot be automated. Use TextEdit unless stated otherwise.

### Core flow (User Story 1)

1. Grant Accessibility access when prompted (or from the menu).
2. Copy the word `marker` to the clipboard.
3. Type `i has went to the store yesterday and buyed three apple`, select it, press ⌃⌥P.
   - The menu bar icon shows the working state within half a second.
   - The sentence is replaced by a corrected one, with nothing added around it.
4. Paste somewhere else: `marker` appears (clipboard restored).
5. Press ⌘Z in TextEdit: the original sentence returns.
6. Repeat step 3 in a browser text field and in an Electron app (e.g. Slack or VS Code).
7. Copy an image, repeat step 3, then paste into Preview (File → New from Clipboard): the
   image is still there.
8. If a clipboard manager is running, confirm neither the original nor the polished sentence
   appears in its history.

### Prompt (User Story 2)

1. Open Settings…; the window comes to the front and the default prompt is shown.
2. Change it to `Translate the text to Italian.` and Save; polish an English sentence: the
   result is Italian.
3. Quit and reopen the app: the Italian prompt is still there.
4. Clear the prompt: Save is disabled.
5. Reset to Default: polishing behaves as in the core flow.

### Shortcut (User Story 3)

1. In Settings…, record ⌃⌥⌘L. It triggers the action; ⌃⌥P no longer does.
2. Quit and reopen: ⌃⌥⌘L still works.
3. Try to record a plain `L`: it is not accepted and the shortcut is unchanged.
4. Try to record ⌘Q or another system-reserved combination: it is refused or warned about,
   and the previous shortcut keeps working.

### Failures (User Story 4)

For each, confirm the stated message, that the document is unchanged, and that a previously
copied `marker` still pastes.

| Setup | Expected message |
|-------|------------------|
| Remove Minccino from Accessibility in System Settings, press the shortcut | Needs Accessibility access |
| Nothing selected | No text is selected |
| Select more than 20,000 characters | Selection is too long |
| Temporarily rename the `claude` executable | Claude Code was not found |
| Turn off the network | Claude Code reported an error, or did not answer within 60 seconds |

### Edge cases

1. Press the shortcut twice quickly: only one replacement happens.
2. Press the shortcut, then switch to another app before the result arrives: nothing is
   pasted there; a message says the polished text is on the clipboard; pasting gives it.
3. Select text on a web page (not in a field) and press the shortcut: the page is unchanged
   and the polished text is on the clipboard. (Known limitation: apps that do not report the
   selection as read-only will instead end with the clipboard restored.)
4. While an action runs, keep typing in another field of the same app: the result is not
   inserted there.

### Timing

- Measure key press to replaced text for a ~100-word paragraph and compare with
  `time claude -p …` using the same flags from Terminal: the app adds less than 1 s (SC-002).

### Launch context

- Launch the app from Finder (not from Terminal) and run the core flow once, to confirm the
  agent is found and signed in without the shell's environment.
