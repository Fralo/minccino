# Feature Specification: Text Polish Shortcut

**Feature Branch**: `001-text-polish-shortcut`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "This is a brand new project. The goal of this project is to build something that behaves like the https://github.com/p0deje/Maccy Application, but the purpose is different. More often than not, I find myself just copying what I'm writing, paste it into cloud to ask it to polish what I'm writing, and then just copy the text back. The goal of this project of this application, which needs to be a Mac application built in Swift, is to automatically do this process by just copying what the user has currently selected, and paste the result of the command line agent installed on the system, like cloud with the dash P argument to have a non-interactive prompt and paste there the result. For this simple iteration, we are going to use a simple UI where we configure a default prompt that can be edited, and the shortcut that the system is going to utilize for this polish action."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Polish selected text in place (Priority: P1)

While writing in any application (mail, chat, notes, a browser text field), the user selects a piece of text and presses a global keyboard shortcut. Without leaving the application they are in, the selected text is sent, together with the configured polish prompt, to the command-line AI agent installed on their Mac, and the selection is replaced by the polished version the agent returns.

This replaces today's manual routine: copy the text, switch to the AI assistant, paste, ask it to polish, copy the answer, switch back, paste.

**Why this priority**: This is the entire reason the app exists. With only this story, using a built-in prompt and a built-in shortcut, the app already removes the manual round trip.

**Independent Test**: Select a sentence with obvious typos in any text editor, press the shortcut, and confirm the sentence is replaced by a corrected version without touching any other application.

**Acceptance Scenarios**:

1. **Given** the app is running and text is selected in an editable field of another application, **When** the user presses the polish shortcut, **Then** the selected text is replaced by the agent's polished version in that same field.
2. **Given** a polish action has been triggered, **When** the agent is still working, **Then** the app shows a visible "working" indication until the action finishes or fails.
3. **Given** a polish action completed successfully, **When** the user pastes afterwards, **Then** they get whatever was on their clipboard before the polish action, not the original or polished text.
4. **Given** the agent returns a result, **When** it is inserted, **Then** only the polished text is inserted, with no extra commentary, quotes, or surrounding whitespace added by the app.
5. **Given** the polished result is not what the user wanted, **When** they use the host application's undo, **Then** the original text is restored as with any normal paste.

---

### User Story 2 - Edit the polish prompt (Priority: P2)

The user opens the app's settings and sees the prompt that is sent to the agent along with their text. A sensible default is already filled in. They can edit it (for example "fix grammar only, keep my tone" or "rewrite in formal English"), and from then on every polish action uses their version. They can return to the default at any time.

**Why this priority**: "Polish" means something different to each person and context. Without this, the app works but produces results in only one fixed style.

**Independent Test**: Change the prompt to "Translate the text to Italian", run the polish action on an English sentence, and confirm the result is Italian. Reset to default and confirm polishing behaves as before.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** the user opens settings, **Then** a default polish prompt is shown and is editable.
2. **Given** the user edited and saved the prompt, **When** they trigger a polish action, **Then** the agent's result reflects the edited prompt.
3. **Given** the user edited the prompt, **When** they quit and relaunch the app, **Then** their edited prompt is still in place.
4. **Given** the user has a custom prompt, **When** they choose to reset it, **Then** the original default prompt is restored.
5. **Given** the user clears the prompt entirely, **When** they try to save it, **Then** the app does not accept an empty prompt and keeps the previous one.

---

### User Story 3 - Choose the polish shortcut (Priority: P3)

The user opens settings and records the key combination that triggers the polish action, so it does not collide with shortcuts they already use and fits their habits.

**Why this priority**: A default shortcut makes the app usable out of the box; customization matters only once the default collides with something or feels awkward.

**Independent Test**: Record a new key combination in settings, confirm the new one triggers the polish action and the old one no longer does.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** the user opens settings, **Then** the current (default) polish shortcut is displayed.
2. **Given** the user records a new key combination, **When** they press it in any application, **Then** the polish action runs, and the previous combination no longer triggers it.
3. **Given** the user set a custom shortcut, **When** they quit and relaunch the app, **Then** the custom shortcut is still active.
4. **Given** the user tries to record a combination without a modifier key (for example a single letter), **When** they confirm it, **Then** the app rejects it and keeps the previous shortcut.

---

### User Story 4 - Understand and recover when polishing cannot happen (Priority: P3)

When the polish action cannot complete — the system permissions the app needs are missing, no agent is installed, nothing is selected, or the agent fails — the user is told what went wrong and what to do about it, and their text and clipboard are left exactly as they were.

**Why this priority**: The app modifies the user's text in other applications; silent failures or lost text would destroy trust. It ranks below the core flow only because the happy path must exist first.

**Independent Test**: Trigger the polish action with no text selected, and separately with the agent unavailable; confirm in both cases a clear message appears and the document and clipboard are unchanged.

**Acceptance Scenarios**:

1. **Given** the app lacks the system permission required to read the selection and insert text in other applications, **When** the user launches the app or triggers the action, **Then** the app explains what is needed and guides the user to where it can be granted.
2. **Given** no supported agent is found on the system, **When** the user triggers the action, **Then** the app reports that the agent is missing and nothing in the user's document changes.
3. **Given** nothing is selected, **When** the user triggers the action, **Then** the app reports that there is no selected text and does not contact the agent.
4. **Given** the agent fails, returns nothing, or exceeds the time limit, **When** the action ends, **Then** the original selection is untouched, the user's clipboard is as it was before, and a message states the reason.

---

### Edge Cases

- **Trigger while already working**: Pressing the shortcut again while a polish action is in progress does not start a second one; the extra press is ignored.
- **User moves away while the agent works**: If the user switched to a different application before the result arrives, the app does not paste into the wrong place; the polished text is instead left on the clipboard and the user is told it is ready to paste.
- **Selection in a non-editable place** (for example text on a web page): the text can be read but not replaced; the outcome is the same as above — the polished text ends up available for the user to paste, and nothing else is altered.
- **Very long selection**: Text above the supported length is refused with a clear message instead of being silently truncated.
- **Non-text selection** (image, file): treated as "no selected text".
- **Rich text**: The polished result is inserted as plain text; formatting inside the replaced selection (bold, links) is not preserved.
- **Non-text clipboard content**: If the clipboard held something other than text (an image, files) before the action, it is still restored afterwards.
- **Shortcut conflict**: If the chosen combination is already claimed system-wide and cannot be registered, the user is told and the previous shortcut stays active.
- **Password and other protected fields**: Where the system prevents reading the selection, the action behaves as "no selected text".
- **Agent not signed in or asking for interaction**: The agent is never given a chance to prompt the user; any such situation is treated as an agent failure with the agent's message shown.

## Requirements *(mandatory)*

### Functional Requirements

**Polish action**

- **FR-001**: The app MUST run in the background and remain available from the menu bar without requiring an open window.
- **FR-002**: The app MUST provide a system-wide keyboard shortcut that triggers the polish action from any application.
- **FR-003**: On trigger, the app MUST capture the text currently selected in the frontmost application.
- **FR-004**: The app MUST send the configured prompt together with the captured text to the command-line AI agent installed on the user's system, in a single non-interactive request, and collect the agent's text response.
- **FR-005**: The app MUST replace the selection with the agent's response in the application and field where the action was triggered.
- **FR-006**: The app MUST insert only the agent's response, trimmed of leading and trailing whitespace, with nothing added.
- **FR-007**: The app MUST show a visible indication while a polish action is in progress and clear it when the action finishes or fails.
- **FR-008**: The app MUST allow only one polish action at a time and ignore triggers received while one is in progress.
- **FR-009**: The app MUST restore the user's previous clipboard contents after a polish action completes, except when the polished result is intentionally left on the clipboard under FR-010.
- **FR-010**: If the application that was frontmost at trigger time is no longer frontmost when the result arrives, the app MUST NOT insert the result; it MUST leave the polished text on the clipboard and notify the user.

**Settings**

- **FR-011**: The app MUST provide a settings window, reachable from the menu bar, containing the polish prompt and the polish shortcut.
- **FR-012**: The app MUST ship with a default polish prompt that corrects grammar, spelling, and clarity while preserving the original meaning, tone, and language, and instructs the agent to return only the revised text.
- **FR-013**: Users MUST be able to edit the polish prompt, and MUST be able to reset it to the default.
- **FR-014**: The app MUST reject an empty prompt.
- **FR-015**: The app MUST ship with a default polish shortcut, and users MUST be able to replace it by recording a new key combination that includes at least one modifier key.
- **FR-016**: The app MUST persist the prompt and shortcut across restarts, and changes MUST take effect immediately without restarting.

**Failure handling**

- **FR-017**: The app MUST detect when the system permissions it needs are missing, explain why they are needed, and direct the user to where they can be granted.
- **FR-018**: The app MUST tell the user, without modifying their text or clipboard, when: no text is selected, the selection exceeds the supported length, the agent is not installed, the agent fails or returns an empty response, or the agent exceeds the time limit.
- **FR-019**: The app MUST stop waiting for the agent after a fixed time limit and treat the action as failed.
- **FR-020**: Failure messages MUST state the cause in plain language and, when the agent itself reported an error, include that error.
- **FR-021**: The app MUST provide a way to quit from the menu bar.

**Privacy**

- **FR-022**: The app MUST NOT send the selected text anywhere other than to the locally installed agent, and MUST NOT keep a history of original or polished texts.

### Key Entities

- **Polish Prompt**: The instruction sent to the agent with every polish action. Has a built-in default value and an optional user-edited value; never empty.
- **Polish Shortcut**: The system-wide key combination that triggers the action. Has a built-in default and an optional user-chosen value; always includes at least one modifier key.
- **Polish Action**: One run of the flow — the captured selection, the application it came from, the prompt used, and an outcome (replaced in place, left on clipboard, or failed with a reason). Exists only for the duration of the run and is not stored.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can polish a selected paragraph with a single key press and no application switching, compared with the six manual steps (copy, switch, paste, ask, copy, switch back and paste) it takes today.
- **SC-002**: The time from key press to replaced text exceeds the agent's own response time by no more than 1 second.
- **SC-003**: For a selection of up to 500 words, the polished text replaces the selection within 30 seconds in at least 95% of attempts under normal network conditions.
- **SC-004**: The working indication appears within half a second of pressing the shortcut.
- **SC-005**: In 100% of failed polish actions, the user's original text and prior clipboard contents are unchanged.
- **SC-006**: In 100% of successful in-place replacements, the user's prior clipboard contents are restored afterwards.
- **SC-007**: A first-time user can go from launching the app to a first successful polish, including granting permissions, in under 3 minutes.
- **SC-008**: A user can change the prompt or the shortcut in under 30 seconds, and the next polish action uses the new setting.
- **SC-009**: Every failure produces a message from which the user can tell which of the known causes occurred (permissions, no selection, too long, agent missing, agent error, timeout).

## Assumptions

- **Platform and technology constraint**: Per the user's request, this is a native Mac application written in Swift, living in the menu bar in the style of Maccy (background utility, global shortcut, small settings window). Only the general behaviour is borrowed from Maccy; clipboard history is not part of this product.
- **Agent**: "cloud with the dash P argument" in the description is read as the Claude Code command-line tool (`claude -p`), run in its non-interactive print mode. This iteration targets that one agent. Choosing a different agent or a custom command is out of scope, as the described settings contain only the prompt and the shortcut.
- **Agent setup**: The user has already installed and signed in to the agent; the app does not install, update, or authenticate it. The agent's own data handling and cost apply to what is sent.
- **Single prompt, single shortcut**: One prompt and one shortcut exist. Multiple named prompts, per-application prompts, and per-prompt shortcuts are out of scope.
- **Clipboard restored**: Because the goal is to remove the copy-and-paste round trip, the action is treated as an in-place replacement and the user's clipboard is put back afterwards, rather than left holding the polished text.
- **No preview**: The result is inserted directly without a confirmation or diff step; the host application's undo is the way back.
- **Plain text only**: Input and output are plain text.
- **Time limit**: The agent is given 60 seconds before the action is treated as failed.
- **Length limit**: Selections up to roughly 20,000 characters are supported.
- **Feedback channel**: Progress is shown on the menu bar item and failures through a system notification or equivalent unobtrusive message; the app never takes focus away from the application being written in.
- **Launch at login**: Not included in this iteration; the user starts the app themselves.
- **Single user, personal use**: The app is distributed for the author's own use; store distribution, licensing, and auto-update are out of scope.
- **System permissions**: The user is able and willing to grant the system permission the app needs to act on other applications.
