---

description: "Task list for the Text Polish Shortcut feature"
---

# Tasks: Text Polish Shortcut

**Input**: Design documents from `/specs/001-text-polish-shortcut/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: Included for `MinccinoCore` only. The spec does not ask for TDD, but constitution
Principle V requires automated tests for decision logic, including every failure path. Each
core task therefore owns its source file and its own test file. System-facing code is verified
manually (quickstart.md).

**Organization**: Tasks are grouped by user story. The task list is shaped for several agents
working at once; see "Rules for parallel work" first.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel with the other [P] tasks of the same wave (different files,
  prerequisites already complete)
- **[Story]**: Which user story this task belongs to (US1–US4)
- **👤**: Needs a person at the keyboard (permissions, real apps); an agent cannot complete it

## Path Conventions

- Core logic: `Sources/MinccinoCore/`, tests in `Tests/MinccinoCoreTests/` (Swift package at
  the repository root)
- App: `Minccino/` (single Xcode target in `Minccino.xcodeproj`)
- Configuration: `Config/`

## Rules for parallel work

These rules are what make the [P] tasks independent. Every agent follows them.

1. **One owner per file.** A task may create or edit only the files named in its description.
   No two tasks in the same wave name the same file.
2. **Frozen interfaces.** After T003, the files `Ports.swift`, `PolishOutcome.swift`, and
   `Target.swift` are not edited by any later task. After T007, the public names and
   signatures in the app's placeholder files are not changed; later tasks replace the bodies.
   If an interface turns out to be wrong, stop and report it instead of changing it.
3. **Never edit `Minccino.xcodeproj`.** The app folder is folder-synchronised (T002), so a
   new file in `Minccino/` joins the target automatically.
4. **Separate build output.** When building the app, pass
   `-derivedDataPath build/dd-<task id>` so concurrent builds do not collide. The project
   builds without `Config/Local.xcconfig`, so it also works in a fresh git worktree.
5. **Done means it builds.** Core tasks finish with `swift test` passing. App tasks finish
   with `xcodebuild -scheme Minccino -configuration Debug build` succeeding.
6. **No user text in logs.** Do not print or log selections, prompts, replies, or agent error
   text anywhere (constitution Principle II).

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: A package and an app project that both build, with nothing in them yet

- [X] T001 Create the Swift package at the repository root: `Package.swift` (tools 6.0, Swift 6 language mode, macOS 14, library target `MinccinoCore`, test target `MinccinoCoreTests`, no dependencies), a placeholder `Sources/MinccinoCore/MinccinoCore.swift`, and a placeholder Swift Testing test in `Tests/MinccinoCoreTests/SmokeTests.swift`; `swift test` passes
- [X] T002 Create the Xcode project `Minccino.xcodeproj` per plan.md "Project Structure" and research.md items 1 and 8: one macOS app target `Minccino` whose sources are the folder-synchronised group `Minccino/`; package dependencies on the local package (`MinccinoCore`) and `https://github.com/sindresorhus/KeyboardShortcuts` (from 2.0.0); a shared scheme `Minccino`; `Config/Shared.xcconfig` (bundle id, macOS 14 deployment target, Swift 6, hardened runtime on, app sandbox off, automatic signing) with an optional include of `Config/Local.xcconfig`; `Config/Local.xcconfig.example` holding only a `DEVELOPMENT_TEAM` placeholder; `Minccino/Info.plist` with `LSUIElement` true; `Minccino/Assets.xcassets`; and a minimal `Minccino/MinccinoApp.swift` showing a `MenuBarExtra` with a Quit item. Verify with `xcodebuild -scheme Minccino -configuration Debug build`. If a hand-written project file cannot be made to build, stop and report so the target can be created once from Xcode's App template (depends on T001)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Freeze the interfaces every later task codes against, so that the rest can be
done in parallel without touching shared files

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T003 Define the core contracts in `Sources/MinccinoCore/Ports.swift`, `Sources/MinccinoCore/PolishOutcome.swift`, and `Sources/MinccinoCore/Target.swift`, with tests for target matching in `Tests/MinccinoCoreTests/TargetTests.swift`: the six ports from data-model.md "Ports" (`Permissions`, `Clipboard`, `FrontApp`, `Agent`, `Feedback`, `Pause`), the opaque `ClipboardSnapshot`, every case of data-model.md `PolishOutcome` including the failure causes and the two `leftOnClipboard` reasons, an `AgentError` with missing / failed(message) / empty / timedOut, the two limits from data-model.md (selection length, agent time limit) as named constants, and `Target` with data-model.md `Target.processID`, `Target.focusedElement` (an opaque, equatable, sendable token), `Target.acceptsText`, and its matching rule. The `Agent` port takes the prompt text and the selected text and returns the reply or throws `AgentError`; `Feedback` has `setWorking(Bool)` and `finished(PolishOutcome)`. Delete the T001 placeholder source (depends on T001)
- [X] T004 [P] Implement the prompt type in `Sources/MinccinoCore/PolishPrompt.swift` with tests in `Tests/MinccinoCoreTests/PolishPromptTests.swift`: the built-in default per spec FR-012 and the validation rule of data-model.md `PolishPrompt.text`; a failable initialiser that rejects invalid text and an `isDefault` check (depends on T001)
- [X] T005 [P] Implement the outcome-to-message mapping in `Sources/MinccinoCore/Messages.swift` with tests in `Tests/MinccinoCoreTests/MessagesTests.swift`: one function returning the user message (or none) for each data-model.md `PolishOutcome` case, using the wording in contracts/user-interface.md "Messages"; tests assert every failure cause has distinct text (SC-009) (depends on T003)
- [X] T006 [P] Create in-memory fakes for all six ports in `Tests/MinccinoCoreTests/Fakes.swift`: scriptable results, a recorded call log, a clipboard fake that models contents and change count so tests can assert it was restored, and an immediate `Pause` (depends on T003)
- [X] T007 Create the app skeleton and placeholders in `Minccino/` so that every later app task replaces exactly one file. Final versions: `Minccino/AppModel.swift` (`@Observable @MainActor`: `isWorking`, `lastMessage`, `permissionGranted`, `prompt` loaded through `SettingsStore`), `Minccino/ShortcutName.swift` (the `KeyboardShortcuts.Name` for the polish action with the default from data-model.md "Shortcut"), `Minccino/AppFeedback.swift` (implements `Feedback`: updates `AppModel`, maps the outcome through `Messages`, and calls `ToastPanel.show`), `Minccino/MenuContent.swift` (menu per contracts/user-interface.md "Menu bar item", embedding `PermissionMenuItem`), `Minccino/SettingsView.swift` (a form embedding `PromptSettingsSection` and `ShortcutSettingsSection`), and `Minccino/MinccinoApp.swift` (menu bar icon following `isWorking` and `permissionGranted`, `Settings` scene, activation of the app when Settings opens, a call to `AppServices.start(model:)` at launch). Placeholders with fixed signatures and trivial bodies: `Minccino/SettingsStore.swift` (`loadPrompt()`, `savePrompt(_:)`, `resetPrompt()`; returns the default), `Minccino/PromptSettingsSection.swift`, `Minccino/ShortcutSettingsSection.swift`, `Minccino/PermissionMenuItem.swift` (empty view), `Minccino/ToastPanel.swift` (`show(_:)` does nothing), `Minccino/AppServices.swift` (`start(model:)` does nothing). The app builds, shows the menu, opens an empty settings window, and quits (FR-001, FR-011, FR-021) (depends on T002, T003, T004, T005)

**Checkpoint**: Interfaces are frozen. Everything in Phases 3–6 marked [P] can now be done at
the same time by different agents.

---

## Phase 3: User Story 1 - Polish selected text in place (Priority: P1) 🎯 MVP

**Goal**: Pressing the shortcut replaces the selected text with the agent's polished version
and restores the clipboard.

**Independent Test**: Select a sentence with typos in TextEdit, press ⌃⌥P, and confirm it is
replaced by a corrected version without touching any other application (quickstart.md "Core
flow").

### Implementation for User Story 1

- [X] T008 [P] [US1] Implement the agent contract's pure parts in `Sources/MinccinoCore/AgentRequest.swift` with tests in `Tests/MinccinoCoreTests/AgentRequestTests.swift`: composing data-model.md `AgentRequest.input` from a prompt and a selection, carrying data-model.md `AgentRequest.timeout`, the fixed argument list and system prompt, and the mapping from (exit status, standard output, standard error, timed-out flag) to a reply or an `AgentError`, all exactly as in contracts/agent-invocation.md; tests cover each row of "Result mapping" and that the selection is inserted verbatim
- [X] T009 [P] [US1] Implement the action flow in `Sources/MinccinoCore/PolishCoordinator.swift` with tests in `Tests/MinccinoCoreTests/PolishCoordinatorTests.swift`: a `@MainActor` coordinator built from the six ports and a closure supplying the current prompt, with one `trigger()` entry point that follows data-model.md "Action state" and returns a data-model.md `PolishOutcome` for every path (all failure paths included), applies the waits from research.md item 4, enforces the limits from T003, and reports through `Feedback`. Tests in this file use `Fakes.swift` and cover: successful replacement, reply trimmed and inserted unchanged (FR-006), clipboard restored after success (FR-009), both `leftOnClipboard` cases with the result on the clipboard (FR-010), a second trigger ignored while one runs (FR-008), and the working indication on and off (FR-007) (depends on T006)
- [X] T010 [P] [US1] Implement the `Clipboard` port in `Minccino/SystemClipboard.swift` over `NSPasteboard` per research.md item 6: full snapshot and restore of all items and types, change count, read text, and write text tagged with the transient marker
- [X] T011 [P] [US1] Implement the `FrontApp` port in `Minccino/SystemFrontApp.swift` per research.md items 4 and 5: capture a `Target` (frontmost process id, focused Accessibility element as the opaque token, whether its selected text is settable), wait for the shortcut's modifier keys to be released, and post the copy and paste keystrokes with `CGEvent`
- [X] T012 [P] [US1] Implement the `Permissions` port in `Minccino/SystemPermissions.swift`: report whether Accessibility access is granted, request it with the system prompt, and open the Accessibility pane of System Settings
- [X] T013 [P] [US1] Implement the process side of the agent in `Minccino/ClaudeAgent.swift` per contracts/agent-invocation.md "Executable" and "Process": locate the executable (fixed locations, then one login-shell lookup cached for the run), and run a given argument list with given standard input in an empty temporary working directory under a time limit (terminate, then kill), returning exit status, standard output, standard error, and a timed-out flag. No knowledge of prompts or arguments in this file
- [X] T014 [US1] Wire the app together by replacing the placeholder `Minccino/AppServices.swift`: make `ClaudeAgent` conform to the `Agent` port using `AgentRequest` for input, arguments, and result mapping; provide a real `Pause`; build the `PolishCoordinator` with the system adapters, `AppFeedback`, and a prompt closure reading `AppModel.prompt`; register the polish shortcut's handler to call `trigger()`; request Accessibility access once at first launch and refresh `AppModel.permissionGranted` on each trigger (depends on T007, T008, T009, T010, T011, T012, T013)
- [X] T015 [US1] 👤 Run quickstart.md "Core flow" (all eight steps) and "Edge cases" in TextEdit, a browser field, and an Electron app; record results, and if the delays in research.md item 4 need changing, adjust the constants in `Sources/MinccinoCore/PolishCoordinator.swift` and `Minccino/SystemFrontApp.swift` (depends on T014)

**Checkpoint**: The app polishes selected text with the default prompt and default shortcut.

---

## Phase 4: User Story 2 - Edit the polish prompt (Priority: P2)

**Goal**: The prompt can be viewed, edited, saved, and reset, and it survives restarts.

**Independent Test**: Change the prompt to "Translate the text to Italian", polish an English
sentence, and confirm the result is Italian; reset and confirm normal polishing
(quickstart.md "Prompt").

### Implementation for User Story 2

- [X] T016 [P] [US2] Implement prompt persistence by replacing the placeholder `Minccino/SettingsStore.swift`, keeping its signatures: store the custom prompt in `UserDefaults` only when it differs from the default, load it at launch falling back to the default, and remove it on reset, per data-model.md `PolishPrompt.text` and research.md item 10 (depends on T007)
- [X] T017 [P] [US2] Implement the prompt editor by replacing the placeholder `Minccino/PromptSettingsSection.swift` per contracts/user-interface.md "Settings window": multi-line editor bound to a draft, Save and Reset to Default with the enabled/disabled rules given there, validation through data-model.md `PolishPrompt.text`, and updates to `AppModel.prompt` through `SettingsStore` that take effect on the next polish action without a restart (FR-013, FR-014, FR-016) (depends on T007)
- [X] T018 [US2] 👤 Run quickstart.md "Prompt" (all five steps) and record results (depends on T014, T016, T017)

**Checkpoint**: Polishing uses the user's own prompt.

---

## Phase 5: User Story 3 - Choose the polish shortcut (Priority: P3)

**Goal**: The shortcut can be re-recorded in settings and survives restarts.

**Independent Test**: Record a new combination, confirm it triggers the action and the old one
no longer does (quickstart.md "Shortcut").

### Implementation for User Story 3

- [X] T019 [P] [US3] Implement the shortcut recorder by replacing the placeholder `Minccino/ShortcutSettingsSection.swift` per contracts/user-interface.md "Settings window" and research.md item 3: the KeyboardShortcuts recorder bound to the name in `ShortcutName.swift`; in its change handler enforce the modifier rule of data-model.md "Shortcut" by restoring the previous combination when the new one has no modifier, and restore the default when the recorder is cleared, with a short inline explanation in each case (FR-015, FR-016) (depends on T007)
- [X] T020 [US3] 👤 Run quickstart.md "Shortcut" (all four steps), confirm the menu shows the current combination, and record whether the recorder itself rejects modifier-less and reserved combinations (depends on T014, T019)

**Checkpoint**: The shortcut is the user's choice.

---

## Phase 6: User Story 4 - Understand and recover when polishing cannot happen (Priority: P3)

**Goal**: Every failure is explained, and leaves the document and clipboard as they were.

**Independent Test**: Trigger the action with nothing selected, and with the agent
unavailable; confirm a clear message each time and that document and clipboard are unchanged
(quickstart.md "Failures").

### Implementation for User Story 4

- [X] T021 [P] [US4] Add failure-path tests in `Tests/MinccinoCoreTests/PolishCoordinatorFailureTests.swift` using `Fakes.swift`: one test per failed case of data-model.md `PolishOutcome` (permission missing, no selection, non-text selection, selection over the limit, agent missing, agent failed, agent empty, agent timed out), each asserting the outcome, that no paste keystroke was posted, that the clipboard equals its pre-action contents (SC-005), that the agent was not called when capture failed, and that the working indication ended. Fix `Sources/MinccinoCore/PolishCoordinator.swift` only if a test exposes a defect, and say so in the task report (depends on T009)
- [X] T022 [P] [US4] Implement the message panel by replacing the placeholder `Minccino/ToastPanel.swift`, keeping `show(_:)`: a borderless, non-activating `NSPanel` near the menu bar that never becomes key, shows the text, and dismisses itself after about 4 seconds, replacing any message already showing, per research.md item 9 (depends on T007)
- [X] T023 [P] [US4] Implement the permission guidance by replacing the placeholder `Minccino/PermissionMenuItem.swift`: a "Grant Accessibility Access…" item shown only while `AppModel.permissionGranted` is false, which opens the Accessibility pane, and which refreshes the permission state whenever the menu appears, per contracts/user-interface.md "Menu bar item" and "First launch" (FR-017) (depends on T007)
- [X] T024 [US4] 👤 Run quickstart.md "Failures" (all five rows) and confirm the message, the unchanged document, and the unchanged clipboard for each (depends on T014, T022, T023)

**Checkpoint**: All user stories are functional.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Checks that span the stories

- [X] T025 [P] Write `README.md` at the repository root: what the app does, prerequisites, build and run steps, the Accessibility permission and why it is needed, the signing setup with `Config/Local.xcconfig`, and the known limitations listed in plan.md
- [X] T026 [P] Review the whole codebase against the constitution and record findings in the task report: no network calls in the app, no printing or logging of user text, the agent launched without a shell, no settings beyond prompt and shortcut, no decision logic in `Minccino/` that belongs in `Sources/MinccinoCore/`; fix violations in the owning file (depends on T014, T016, T017, T019, T022, T023)
- [X] T027 👤 Run quickstart.md "Timing" and "Launch context": compare key-press-to-replacement time with the same agent call from Terminal (SC-002), and run the core flow once with the app launched from Finder (depends on T015)
- [X] T028 Confirm a clean result from `swift test` and from `xcodebuild -scheme Minccino -configuration Release build` with no warnings, and update `specs/001-text-polish-shortcut/research.md` to change each item marked Unverified to its observed result (depends on T015, T018, T020, T024, T027)

---

## Dependencies & Execution Order

### Waves

Tasks in the same wave can all run at once. A wave starts when the tasks it depends on are done.

| Wave | Tasks | Agents | Notes |
|------|-------|--------|-------|
| 1 | T001 | 1 | |
| 2 | T002, T003, T004 | 3 | T002 touches only the project and `Minccino/`; T003 and T004 only the package |
| 3 | T005, T006, T008, T010, T011, T012, T013 | 7 | T005, T006, T008 need T003; the four app adapters need T002 and T003 |
| 4 | T007, T009 | 2 | T007 needs T004, T005; T009 needs T006 |
| 5 | T014, T016, T017, T019, T021, T022, T023, T025 | 8 | T014 also needs every Wave 3 app adapter and T008 |
| 6 | T026 | 1 | Automated review once the code is complete |
| 7 | T015, T018, T020, T024, T027 | person | Manual verification |
| 8 | T028 | 1 | |

T010–T013 are listed under User Story 1 but only need T002 and T003, so they can start in
Wave 3 rather than waiting for the skeleton.

### Phase Dependencies

- **Setup (Phase 1)**: none
- **Foundational (Phase 2)**: needs Setup; blocks all stories
- **User Stories (Phases 3–6)**: need Foundational; independent of each other at the file level
- **Polish (Phase 7)**: needs the stories being shipped

### User Story Dependencies

- **US1 (P1)**: needs only Foundational. It is the MVP.
- **US2 (P2)**: code needs only Foundational. Verifying it end to end (T018) needs US1's
  wiring (T014), because the prompt is only observable through a polish action.
- **US3 (P3)**: code needs only Foundational; verification (T020) needs T014 for the same reason.
- **US4 (P3)**: T022 and T023 need only Foundational; T021 needs the coordinator (T009);
  verification (T024) needs T014.

### File ownership

No file appears twice among tasks that can run at the same time.

| File | Created by | Later replaced or edited by |
|------|-----------|------------------------------|
| `Sources/MinccinoCore/Ports.swift`, `PolishOutcome.swift`, `Target.swift` | T003 | nobody (frozen) |
| `Sources/MinccinoCore/PolishPrompt.swift` | T004 | — |
| `Sources/MinccinoCore/Messages.swift` | T005 | — |
| `Sources/MinccinoCore/AgentRequest.swift` | T008 | — |
| `Sources/MinccinoCore/PolishCoordinator.swift` | T009 | T021 or T015 only to fix a defect or tune a delay |
| `Tests/MinccinoCoreTests/Fakes.swift` | T006 | — |
| `Minccino/MinccinoApp.swift` | T002 | T007 |
| `Minccino/AppServices.swift` | T007 (placeholder) | T014 |
| `Minccino/SettingsStore.swift` | T007 (placeholder) | T016 |
| `Minccino/PromptSettingsSection.swift` | T007 (placeholder) | T017 |
| `Minccino/ShortcutSettingsSection.swift` | T007 (placeholder) | T019 |
| `Minccino/ToastPanel.swift` | T007 (placeholder) | T022 |
| `Minccino/PermissionMenuItem.swift` | T007 (placeholder) | T023 |
| `Minccino/SystemClipboard.swift`, `SystemFrontApp.swift`, `SystemPermissions.swift`, `ClaudeAgent.swift` | T010–T013 | T015 (`SystemFrontApp.swift` delays only) |

---

## Parallel Example: Wave 3

```text
Task: "T005 Implement the outcome-to-message mapping in Sources/MinccinoCore/Messages.swift"
Task: "T006 Create in-memory fakes in Tests/MinccinoCoreTests/Fakes.swift"
Task: "T008 Implement the agent contract's pure parts in Sources/MinccinoCore/AgentRequest.swift"
Task: "T010 Implement the Clipboard port in Minccino/SystemClipboard.swift"
Task: "T011 Implement the FrontApp port in Minccino/SystemFrontApp.swift"
Task: "T012 Implement the Permissions port in Minccino/SystemPermissions.swift"
Task: "T013 Implement the process side of the agent in Minccino/ClaudeAgent.swift"
```

## Parallel Example: Wave 5

```text
Task: "T014 Wire the app together in Minccino/AppServices.swift"
Task: "T016 Implement prompt persistence in Minccino/SettingsStore.swift"
Task: "T017 Implement the prompt editor in Minccino/PromptSettingsSection.swift"
Task: "T019 Implement the shortcut recorder in Minccino/ShortcutSettingsSection.swift"
Task: "T021 Add failure-path tests in Tests/MinccinoCoreTests/PolishCoordinatorFailureTests.swift"
Task: "T022 Implement the message panel in Minccino/ToastPanel.swift"
Task: "T023 Implement the permission guidance in Minccino/PermissionMenuItem.swift"
Task: "T025 Write README.md"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Waves 1–4, restricted to T001–T013
2. T014, then T015 with a person at the keyboard
3. **Stop and validate**: the core flow works with the default prompt and shortcut. At this
   point failures are reported only in the menu's last-message line, because the message
   panel and the permission menu item are still placeholders.

### Incremental Delivery

1. Setup + Foundational → interfaces frozen
2. US1 → validate → usable MVP
3. US2 → validate → custom prompt
4. US3 → validate → custom shortcut
5. US4 → validate → visible failure messages and permission guidance

### Parallel Agent Strategy

1. One agent does T001.
2. Follow the wave table: start every task of a wave together, each agent with exactly one
   task and the "Rules for parallel work" section.
3. After each wave, build once on the combined result (`swift test`, then `xcodebuild`)
   before starting the next wave, so an interface mismatch is caught where it was introduced.
4. Batch the 👤 tasks into one manual session after Wave 6.

---

## Notes

- Seven tasks are sequential by nature: T001, T002/T003 (setup and interface freeze), T007
  (skeleton), T014 (wiring), and the final checks. Everything else is one-file work.
- T015, T018, T020, T024, T027 cannot be done by an agent: they need Accessibility access
  granted to the built app and interaction with other applications.
- T021 and T015 are the only tasks allowed to touch a file another task created, and only
  for the narrow reasons stated.
- Commit after each wave rather than after each task, so parallel work lands together.

---

## Phase 8: Convergence

- [X] T029 CRITICAL: Explain why Accessibility access is needed when it is requested at first launch and next to "Grant Accessibility Access…" (today the app only fires the system prompt in `Minccino/AppServices.swift` and shows an unexplained menu item in `Minccino/PermissionMenuItem.swift`; the reason appears only after a failed trigger) per Constitution II, FR-017, US4/AC1 (contradicts)
- [ ] T030 👤 Run quickstart.md "Edge cases" (all four) and "Core flow" in a browser field and an Electron app, itemise each result in the research.md "Verification log", and adjust the research.md item 4 delays if needed per T015, FR-008, FR-010, US1/AC1–AC5 (partial)
- [ ] T031 👤 Record in the research.md "Verification log" whether the recorder rejects a modifier-less key and a system-reserved combination (⌘Q) and keeps the previous shortcut, per T020, FR-015, US3/AC4, Edge Case "Shortcut conflict" (partial)
- [ ] T032 👤 Run quickstart.md "Timing": compare key-press-to-replacement time with the same `claude -p` call from Terminal and record the result per T027, SC-002 (partial)
- [X] T033 Review the scripts/install.sh release-install path and the tag-triggered release job in `.github/workflows/ci.yml` (not in spec, plan, or tasks; spec Assumptions put distribution out of scope; the script strips quarantine and resets the Accessibility grant): justify them in plan.md or remove them, per plan: Project Structure, Constitution IV (unrequested)
- [X] T034 Update each item still marked **Unverified** in `specs/001-text-polish-shortcut/research.md` (items 1, 2, 3, 4, 5, 7, 8) to its observed result from the Verification log and T030–T032, and confirm `xcodebuild -scheme Minccino -configuration Release build` has no warnings, per T028 (partial)
- [X] T035 Remove the leftover placeholder test `Tests/MinccinoCoreTests/SmokeTests.swift` per T001/T003 (unrequested)
