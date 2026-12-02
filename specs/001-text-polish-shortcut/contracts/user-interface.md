# Contract: User Interface

Everything the user can see or do. The app has no Dock icon and no main window.

## Menu bar item

| State | Icon |
|-------|------|
| Idle | Static app symbol |
| Working (an action is running) | Distinct "working" symbol, shown within 0.5 s of the trigger (SC-004) |
| Accessibility permission missing | Idle symbol with a warning variant |

Menu, top to bottom:

| Item | Shown | Action |
|------|-------|--------|
| *Last message* (disabled text) | After any message, until the next successful action | none |
| Grant Accessibility Access… | Only while the permission is missing | Opens the Accessibility pane of System Settings |
| Polish Selection  *(shortcut shown)* | Always | Informational; shows the current shortcut. Disabled, because opening the menu moves focus away from the selection |
| Settings… | Always | Opens the settings window and brings it to the front |
| Quit Minccino | Always | Quits (FR-021) |

## Settings window

One fixed-size window, the app's standard Settings window (⌘, also opens it while the app is active).

| Control | Behaviour |
|---------|-----------|
| Prompt (multi-line text) | Shows the current prompt |
| Save | Stores the prompt. Disabled while the text is empty or whitespace only, or unchanged (FR-014) |
| Reset to Default | Restores the built-in prompt immediately. Disabled when the default is already in use |
| Shortcut recorder | The KeyboardShortcuts recorder control. Shows the current combination; click, then press a combination to replace it. If the recorder is cleared, the app puts the default shortcut back, so there is always one |
| Recorder feedback | A combination without a modifier key, or one that is unavailable, is not accepted and the previous shortcut stays (FR-015). The wording of these warnings comes from the recorder control |

Changes apply immediately; there is no restart (FR-016). Opening settings is the only time the
app takes focus, and only because the user asked.

## Messages

Shown in a small panel near the menu bar that does not take focus and dismisses itself after
about 4 seconds; also kept as the menu's last message.

| Outcome | Message |
|---------|---------|
| `replaced` | *(none)* |
| `ignored` | *(none)* |
| `leftOnClipboard(targetChanged)` | Polished text is on your clipboard. You switched away, so it was not pasted. |
| `leftOnClipboard(targetReadOnly)` | Polished text is on your clipboard. The selection can't be replaced here. |
| `permissionMissing` | Minccino needs Accessibility access to read and replace your selection. Use "Grant Accessibility Access…" in the menu. |
| `noSelection` | No text is selected. |
| `selectionTooLong(n)` | The selection is too long (*n* characters; the limit is 20,000). |
| `agentMissing` | Claude Code was not found. Install it and make sure the `claude` command works in Terminal. |
| `agentFailed(message)` | Claude Code reported an error: *message* |
| `agentEmpty` | Claude Code returned no text. |
| `agentTimedOut` | Claude Code did not answer within 60 seconds. |

Each failure cause has its own wording, so the user can tell them apart (SC-009).

## First launch

1. If Accessibility access is missing, a message explains why it is needed
   ("Minccino needs Accessibility access to copy your selected text and paste the polished
   version back."), the system's own permission prompt is requested once, and the menu shows
   the same explanation above "Grant Accessibility Access…" (FR-017).
2. The app re-checks the permission each time the shortcut is pressed and each time the menu
   opens, so granting it takes effect without relaunching.
