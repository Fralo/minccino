# Implementation Plan: Text Polish Shortcut

**Branch**: `001-text-polish-shortcut` | **Date**: 2026-12-01 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/001-text-polish-shortcut/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

A menu bar app that, on a global shortcut, copies the current selection, sends it with a
configurable prompt to the locally installed Claude Code CLI, and pastes the reply over the
selection, restoring the user's clipboard afterwards.

Technical approach: an Xcode project with a SwiftUI app target (`Minccino`) and a local Swift
package (`MinccinoCore`). The package is Foundation-only and decides every outcome; the app
supplies the clipboard, synthetic keystrokes, agent process, and UI, and uses the
KeyboardShortcuts package for the global shortcut and its recorder. The agent is run without
tools, without session persistence, and with the selection passed on standard input.
Decisions and measurements are in [research.md](./research.md).

**Revision note**: This plan was first written for a machine with only the Command Line Tools
(AppKit, no dependencies, script-built bundle). After Xcode 27.2 was installed it was revised
to the SwiftUI stack described here.

## Technical Context

**Language/Version**: Swift 6.4 (Swift 6 language mode), Xcode 27.2

**Primary Dependencies**: SwiftUI (menu bar item, settings); AppKit (pasteboard, message
panel); ApplicationServices (Accessibility, synthetic keystrokes); Foundation `Process`;
KeyboardShortcuts 3.x (3.1.0 or later, needed for macOS 26+) (third-party, MIT) for the global shortcut and recorder

**Storage**: `UserDefaults` (prompt; shortcut via KeyboardShortcuts). No other persistence.

**Testing**: Swift Testing via `swift test` on the `MinccinoCore` package

**Target Platform**: macOS 14+, Apple silicon and Intel; verified only on macOS 27.2 (arm64)

**Project Type**: desktop-app (menu bar utility); Xcode project plus a local Swift package

**Performance Goals**: working indication within 0.5 s of trigger (SC-004); app overhead under
1 s beyond the agent's response time (SC-002); 500-word selection replaced within 30 s (SC-003).
Measured agent round trip for a short sentence with the chosen flags: about 3.4 s.

**Constraints**: not sandboxed; one permission (Accessibility); never takes focus except when
Settings is opened; app makes no network requests; no user text on disk or in logs; agent
time limit 60 s; selection limit 20,000 characters

**Scale/Scope**: single user; one prompt, one shortcut; one settings window; about two dozen
small source files

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
|-----------|------|--------|
| I. The User's Text Is Never Lost | Every non-success outcome leaves the document unchanged and the clipboard restored (outcome table, data model). Insertion only after the target check (research 5). Over-long input refused, not truncated. | Pass |
| II. Private by Default | App makes no network calls; text goes only to the agent's standard input; agent run with `--no-session-persistence`; clipboard writes tagged transient; no logging of text; one permission, explained in the UI. | Pass |
| III. Stay Out of the Way | Single shortcut, no window; messages in a non-activating panel; distinct message per cause; lean agent flags cut about 2 s of startup. | Pass |
| IV. Simplicity First | One third-party dependency, justified below; no settings beyond prompt and shortcut; no agent selection, history, or preview. | Pass |
| V. Testable Core, Thin System Edges | All decisions in `MinccinoCore` behind six ports; tests use fakes and never call the agent; non-automatable behaviour listed in quickstart. | Pass |
| Platform constraints | Native Swift menu bar app; agent non-interactive with time limit; no shell interpolation; minimum macOS stated. | Pass |

**Dependency justification (Principle IV)**: KeyboardShortcuts replaces hand-written hot-key
registration, a recorder control, layout-aware key naming, persistence, and conflict warnings
(several hundred lines of keyboard-handling code). Writing that directly was the previous
plan; it was dropped once the package could be built. Details in research item 3.

**Post-design re-check (after Phase 1 and after the revision)**: Pass. No violations to
justify.

**Distribution**: `scripts/install.sh` and the tag-triggered release job in
`.github/workflows/ci.yml` are kept so the app can be installed without Xcode. They are build
tooling, not app features: the app itself is unchanged by them. The script clears the quarantine
flag (the build is ad-hoc signed, not notarised) and resets the Accessibility grant, because each
release has a new signature and macOS would otherwise show a stale grant as enabled.

Known gaps that are limitations, not violations (recorded in research and quickstart):

- Field-level target confirmation falls back to app-level in apps that expose no focused
  element.
- A read-only target that does not report itself as such is not detected; the outcome is then
  "nothing pasted, clipboard restored" rather than "result left on clipboard".
- Shortcut validation (FR-015) is performed by the recorder control, so it is verified
  manually rather than by automated tests.

## Project Structure

### Documentation (this feature)

```text
specs/001-text-polish-shortcut/
├── plan.md              # This file
├── research.md          # Phase 0: decisions and measurements
├── data-model.md        # Phase 1: types, outcomes, state, ports
├── quickstart.md        # Phase 1: build, run, verification steps
├── contracts/
│   ├── agent-invocation.md
│   └── user-interface.md
├── checklists/
│   └── requirements.md
└── tasks.md             # Created by /speckit-tasks
```

### Source Code (repository root)

```text
Package.swift                      # local package: MinccinoCore + tests
Sources/
└── MinccinoCore/                  # Foundation only; fully unit-tested
    ├── PolishCoordinator.swift    # the action's flow and single-action rule
    ├── PolishOutcome.swift        # outcomes and failure causes
    ├── Ports.swift                # Permissions, Clipboard, FrontApp, Agent, Feedback, Pause
    ├── Target.swift               # trigger-time target and matching
    ├── AgentRequest.swift         # request composition, arguments, result mapping
    ├── PolishPrompt.swift         # default prompt and validation
    └── Messages.swift             # outcome → user message
Tests/
└── MinccinoCoreTests/             # Swift Testing, in-memory fakes
Minccino.xcodeproj                 # app target; depends on MinccinoCore and KeyboardShortcuts
Minccino/                          # app sources (SwiftUI + thin system edges)
├── MinccinoApp.swift              # @main: MenuBarExtra and Settings scenes
├── AppModel.swift                 # @Observable state: working, last message, permission, prompt
├── AppServices.swift              # wiring: coordinator, adapters, shortcut handler
├── AppFeedback.swift              # Feedback port → AppModel and message panel
├── ShortcutName.swift             # the polish shortcut and its default
├── MenuContent.swift              # menu items
├── PermissionMenuItem.swift       # "Grant Accessibility Access…"
├── SettingsView.swift             # settings form
├── PromptSettingsSection.swift    # prompt editor, Save, Reset
├── ShortcutSettingsSection.swift  # shortcut recorder
├── SystemClipboard.swift          # snapshot / restore / transient writes
├── SystemFrontApp.swift           # target capture, copy and paste keystrokes
├── SystemPermissions.swift        # Accessibility check and request
├── ClaudeAgent.swift              # locate and run the agent with a time limit
├── ToastPanel.swift               # non-activating message panel (AppKit)
├── SettingsStore.swift            # UserDefaults for the prompt
├── Info.plist                     # LSUIElement
└── Assets.xcassets                # app icon
Config/
├── Shared.xcconfig                # bundle id, deployment target, sandbox off
└── Local.xcconfig                 # untracked: signing team
```

**Structure Decision**: The logic lives in a Swift package at the repository root so that it
can be built and tested with `swift test` alone (Principle V). The app is a single Xcode
target in `Minccino/` that links the package and KeyboardShortcuts. Parsing of the agent
process result lives in `MinccinoCore` (`AgentRequest.swift`) so that `ClaudeAgent.swift` only
starts the process and hands back exit status, output, and error text. The signing team is
kept in an untracked configuration file so that no account identifier is committed.

## Complexity Tracking

No constitution violations; nothing to justify.
