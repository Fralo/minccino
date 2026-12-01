# Data Model: Text Polish Shortcut

**Date**: 2026-12-01 | **Spec**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md)

Only two values are persisted (the prompt and the shortcut). Everything else exists for the
duration of one polish action. Unless noted, the types below live in `MinccinoCore`.

## Persisted

### PolishPrompt

| Field | Type | Rules |
|-------|------|-------|
| `text` | String | Never empty after trimming whitespace (FR-014) |

- `PolishPrompt.default`: the built-in prompt (FR-012). It asks for grammar, spelling, and
  clarity fixes, preserving meaning, tone, and language, and for the revised text only.
- Stored only when it differs from the default; "reset" removes the stored value (FR-013).
- Validation: saving an empty or whitespace-only text is rejected and the previous value kept.

### Shortcut

Owned and stored by the KeyboardShortcuts package; `MinccinoCore` has no type for it.

- Default: Control + Option + P.
- Must include at least one modifier (FR-015); a rejected or unavailable combination leaves
  the previous one active.

## Transient (one polish action)

### Target

Where the action was triggered; used to decide whether inserting is still safe (FR-010).

| Field | Type | Notes |
|-------|------|-------|
| `processID` | Int32 | Frontmost application at trigger time |
| `focusedElement` | opaque, optional | Compared for identity only; absent when the app exposes none |
| `acceptsText` | Bool? | `false` when the app reports the selection cannot be replaced; `nil` when unknown |

Two targets match when the process ids are equal and, if both have a focused element, the
elements are the same.

### ClipboardSnapshot

Opaque value produced and consumed by the clipboard port; holds every item and type that was
on the clipboard before the action so that it can be put back exactly (FR-009).

### AgentRequest

| Field | Type | Notes |
|-------|------|-------|
| `input` | String | Prompt followed by the selection inside `<text>` tags |
| `timeout` | Duration | 60 seconds |

Built by a pure function from `PolishPrompt` and the selection; see
[contracts/agent-invocation.md](./contracts/agent-invocation.md).

### PolishOutcome

The single result of an action. Every case except `replaced` produces a user message.

| Case | Document | Clipboard afterwards | Spec reference |
|------|----------|----------------------|----------------|
| `replaced` | selection replaced | restored | FR-005, FR-009 |
| `leftOnClipboard(reason)` where reason is `targetChanged` or `targetReadOnly` | unchanged | polished text | FR-010 |
| `failed(.permissionMissing)` | unchanged | untouched | FR-017 |
| `failed(.noSelection)` | unchanged | restored | FR-018 |
| `failed(.selectionTooLong(count))` | unchanged | restored | FR-018 |
| `failed(.agentMissing)` | unchanged | restored | FR-018 |
| `failed(.agentFailed(message))` | unchanged | restored | FR-018, FR-020 |
| `failed(.agentEmpty)` | unchanged | restored | FR-018 |
| `failed(.agentTimedOut)` | unchanged | restored | FR-018, FR-019 |
| `ignored` (an action was already running) | unchanged | untouched | FR-008 |

Limits: selection length ≤ 20,000 characters; agent time limit 60 s.

## Action state

```text
idle ──trigger──▶ checkingPermission ──missing──▶ idle   (permissionMissing)
                        │ ok
                        ▼
                    capturing ──nothing / too long──▶ restore clipboard ─▶ idle
                        │ text
                        ▼
                    polishing ──missing / error / empty / timeout──▶ restore clipboard ─▶ idle
                        │ result
                        ▼
                    verifyingTarget ──changed / read-only──▶ result to clipboard ─▶ idle
                        │ same
                        ▼
                    inserting ─▶ restore clipboard ─▶ idle   (replaced)
```

- A trigger received in any state other than `idle` yields `ignored` and changes nothing.
- The "working" indication is on from leaving `idle` until returning to it (FR-007).
- The clipboard is restored on every path that modified it, except the two
  `leftOnClipboard` paths.

## Ports

Protocols through which `MinccinoCore` reaches the system. The app target provides the
real implementations; tests provide fakes.

| Port | Responsibility |
|------|----------------|
| `Permissions` | Report whether the Accessibility permission is granted; ask for it |
| `Clipboard` | Snapshot and restore; change count; read text; write text (tagged transient) |
| `FrontApp` | Capture the current `Target`; post the copy keystroke; post the paste keystroke |
| `Agent` | Given the prompt and the selected text, return the reply or throw missing / failed / empty / timed out. The app's implementation builds the `AgentRequest` |
| `Feedback` | Turn the working indication on or off; receive the finished `PolishOutcome` (the app maps it to a message) |
| `Pause` | Wait for a duration (immediate in tests) |
