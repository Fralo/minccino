# Minccino

Minccino is a macOS menu bar app that polishes the text you have selected in any app.
Press the shortcut and it copies the selection, sends it with your prompt to the locally
installed Claude Code CLI, and pastes the reply over the selection. Your clipboard is
restored afterwards.

## Prerequisites

- macOS 14 or later (so far built only on macOS 27.2, Apple silicon)
- Xcode 27 or later, selected as the active developer directory:
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`
- Claude Code installed and signed in: `echo hello | claude -p` prints a reply in Terminal
- Optional but recommended: signed in to Xcode with an Apple ID (Settings → Accounts), so a
  development certificate exists (see Signing below)

## Build and run

```sh
swift test                                              # tests for the MinccinoCore package
cp Config/Local.xcconfig.example Config/Local.xcconfig  # once; then set your team ID
xcodebuild -scheme Minccino -configuration Debug build
```

Or open `Minccino.xcodeproj` in Xcode and press Run.

The app shows an icon in the menu bar; it has no Dock icon and no main window.

## Accessibility permission

Minccino needs Accessibility access to send the copy and paste keystrokes to the app you are
working in and to check that the same app and field are still focused before it pastes. It
asks for nothing else. Grant it when prompted, or from "Grant Accessibility Access…" in the
menu.

### Signing

macOS ties the Accessibility grant to the app's code signature. `Config/Shared.xcconfig`
signs ad hoc when no development team is set, and macOS then asks for Accessibility access
again after every rebuild. To keep the grant across builds, set your Apple team ID as
`DEVELOPMENT_TEAM` in `Config/Local.xcconfig` (untracked, copied from
`Config/Local.xcconfig.example`). The app is not sandboxed: a sandboxed app could not send
keystrokes to other apps or launch the agent.

## How the agent is called

Minccino runs the `claude` executable directly (never through a shell), looking in
`~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin`, then your login shell's
`command -v claude`. The prompt and the selection go on standard input, with
`-p --no-session-persistence --tools "" --strict-mcp-config --disable-slash-commands
--permission-prompts none --safe-mode` and a fixed system prompt. It runs in an empty
temporary directory with a 60-second time limit. Selections over 20,000 characters are
refused, not truncated.

What follows from this:

- The selected text goes only to the local `claude` process, on standard input. It never
  appears in a command line or environment variable. The app itself makes no network
  requests; Claude Code sends the request to its model as it normally does.
- The agent has no tools and no connected services, so selected text cannot make it act.
- No session is saved by Claude Code, and Minccino keeps no history and does not log or
  write your text to disk.
- Clipboard contents Minccino writes are marked transient, so clipboard managers that honour
  the marker leave them out of their history.

## Shortcut and prompt

The default shortcut is Control-Option-P (⌃⌥P). Change it, and edit or reset the prompt, in
Settings… from the menu bar icon.

## Known limitations

- In apps that expose no focused element, the check before pasting confirms only that the
  same app is in front, not the same field.
- A read-only target that does not report itself as read-only is not detected. The result is
  then "nothing pasted, clipboard restored" instead of "result left on the clipboard".
- Shortcut validation is done by the recorder control (KeyboardShortcuts), so it is checked
  manually, not by automated tests.
- Manual verification in real apps (see quickstart) has not been done yet. Sign-in working
  when the app is launched from Finder is also unverified.

## Design documents

Spec, plan, research, data model, contracts, quickstart (including the manual verification
steps) and tasks are in `specs/001-text-polish-shortcut/`.
