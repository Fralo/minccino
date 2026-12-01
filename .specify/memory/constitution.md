# Minccino Constitution

## Core Principles

### I. The User's Text Is Never Lost

Minccino edits text inside other applications, so every action MUST be safe to fail.

- A failed, cancelled, or timed-out action MUST leave the user's document and clipboard exactly
  as they were before it started.
- Text MUST be replaced only in the application and field where the action was triggered. If
  that target can no longer be confirmed, the result MUST be handed to the user (for example on
  the clipboard, with a notice) instead of being inserted.
- Any clipboard content the app displaces MUST be restored, whatever its type.
- Input MUST never be silently truncated or altered; if it cannot be handled whole, the action
  MUST be refused with a reason.

Rationale: the app is only useful if the user can press the shortcut without first checking
whether it is safe to do so.

### II. Private by Default

- Selected text MUST be passed only to the command-line agent installed on the user's machine.
  The app itself MUST NOT make network requests.
- The app MUST NOT store, log, or keep a history of original or generated text. Diagnostic
  output MUST NOT contain user text.
- The app MUST NOT collect telemetry or analytics.
- The app MUST request only the system permissions its current features need, and MUST explain
  each one to the user before or when it is requested.

Rationale: the app can read whatever the user selects in any application, including
confidential writing.

### III. Stay Out of the Way

- The primary action MUST be completable with a single shortcut and no window.
- The app MUST NOT take keyboard focus away from the application the user is working in.
- Progress and failures MUST be reported unobtrusively, and every failure message MUST name its
  cause in plain language.
- The app MUST NOT add noticeable delay beyond the agent's own response time.

Rationale: the product replaces a manual copy-and-paste round trip; anything that interrupts
the user's writing reintroduces the cost it was built to remove.

### IV. Simplicity First

- Build only what the current specification asks for. Options, abstractions, and extension
  points for unrequested future features MUST NOT be added.
- Prefer platform frameworks over third-party dependencies. Each third-party dependency MUST be
  justified in the implementation plan by what it saves compared with writing the code directly.
- Every user-facing setting MUST trace to a requirement in a specification.
- Deviations from this principle MUST be recorded in the plan's complexity tracking with the
  simpler alternative that was rejected and why.

Rationale: this is a small personal utility; its value depends on staying small enough to
understand and maintain in spare time.

### V. Testable Core, Thin System Edges

- Decision logic (the action's flow, outcomes, validation, settings rules) MUST be separated
  from the code that touches the system (clipboard, global shortcut, focused application,
  agent process, notifications) so that it can be tested without them.
- Decision logic MUST be covered by automated tests, including every failure path named in a
  specification.
- System-facing code MUST be kept thin, and behaviour that cannot be automated MUST be listed
  as manual verification steps in the feature's plan or quickstart.
- Tests MUST NOT call the real agent or depend on network access.

Rationale: most of what can go wrong lives at the boundary with other applications, which is
hard to automate; keeping that boundary thin keeps the untested surface small.

## Platform & Technical Constraints

- Minccino is a native macOS application written in Swift that runs as a menu bar utility.
- AI work is delegated to a command-line agent already installed and authenticated by the
  user, invoked non-interactively. The app MUST NOT embed model access, API keys, or
  credentials, and MUST NOT install or authenticate the agent.
- The agent MUST never be given the opportunity to prompt the user interactively; such a
  situation is a failure to be reported.
- External processes MUST be run with a time limit and MUST be terminated when it expires.
- User text MUST be passed to external processes as data, never interpolated into a shell
  command line.
- The minimum supported macOS version MUST be stated in each implementation plan.

## Development Workflow

- Work follows the Spec Kit flow: specification, plan, tasks, implementation. Code for a
  feature MUST NOT be written before its specification exists.
- Every implementation plan MUST include a Constitution Check against the five principles,
  and any violation MUST be either removed or justified in complexity tracking.
- A feature is done when its automated tests pass and its manual verification steps have been
  performed on a real machine.
- Specifications describe what and why; technology choices belong in plans.

## Governance

- This constitution takes precedence over other project practices and documents. Where a
  specification, plan, or task conflicts with it, the constitution wins or is amended first.
- Amendments are made by editing this file through `/speckit-constitution`, with the reason
  for the change stated, and take effect once approved by the project owner.
- Versioning follows semantic versioning: MAJOR for removing or redefining a principle in an
  incompatible way, MINOR for adding a principle or section or materially expanding guidance,
  PATCH for clarifications and wording.
- Compliance is reviewed at each plan's Constitution Check and again before a feature is
  considered done. Existing specifications and plans MUST be re-checked after a MAJOR or
  MINOR amendment.

**Version**: 1.0.0 | **Ratified**: 2026-12-01 | **Last Amended**: 2026-12-01
