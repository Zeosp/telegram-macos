<!-- claude-projects-attribution: {"github_login":"Zeosp"} -->

Launch task: #3882, what a person can't do yet in the Linux and Windows app ([claim](https://github.com/TelegramMessenger/telegram-macos/issues/3882#issuecomment-8138734103)).

## Key change

Quitting the app asks before it throws away something that isn't sent or saved: a voice or video message that is being recorded, a photo with a caption or a drawing in the send window, a page with unsaved changes.

It asks for Ctrl+Q, for Quit in the tray menu, for the X when it ends the app, and before a restart that installs an update. Every open window is asked in turn, the main one and the chats in windows of their own. "No" or "Cancel" keeps the app and the recording as they were.

## Reason

All these ways called `terminate()` at once. A recorded voice message was gone after one Ctrl+Q, although opening another chat at the same moment does ask. #6112 did this for a chat's own window and left quitting out.

## Architecture

- **Shared part:** `AppQuit` in `TelegramUtils` is the request to quit, and `StartApp` answers it by asking each window. The question itself is the existing one: the rule of a chat's own window moved from `ChatWindows` to `LoomNavigationHost.asksBeforeClosing`, and both use it.
- **Platform step:** none. `terminate()` itself doesn't ask, so the end of the system session on Windows and the end signals on Linux still end the app at once.
- **Other systems:** Linux, Windows and the Mac build of `TelegramHost` share this code. The Quit item that macOS itself adds to the Dock calls `terminate` directly and still doesn't ask.
- **Run on:** Linux. Not run on Windows and the Mac.
- **Swift lines:** as many removed as added. Many tests replaced the platform and made and removed their folder by hand; both are shared now.

## Screenshot/video result (before/after)

### Before

Ctrl+Q while a voice message is being recorded: the app closes, and the recording is gone. There is nothing to show in a picture.

### After

The same step, and Ctrl+Q with a photo and a caption in the send window:

![The app asks before it quits](https://raw.githubusercontent.com/Zeosp/telegram-macos/05777a69a3255c974df795ee31692a5c16c79804/quit-asks.png)

## Confirmation

- **System and commit:** Ubuntu 24.04 x86-64 (X11, openbox), the full app with the sample account. Before: `loom` at f6f943517. After: step 1 with this change on 49aa5710d, built with the public engine branch `loom-macos-pin` at ab2c2ee06f; steps 2 to 4 with an earlier state of it on 84ddac28d.
- **What I did in the app:**
  1. Opened a chat, recorded a voice message, locked it and pressed Ctrl+Q. Before: the app was gone. After: it asks; "No" returns to the recording, which kept running, and "Discard" ends the app. With nothing unsaved, Ctrl+Q ends the app at once.
  2. Clicked the X of the window during a recording, without a tray: it asks, and "Discard" ends the app.
  3. Pasted a photo, typed a caption and pressed Ctrl+Q: it asks "Discard Changes". "Discard" closes the send window and the app stays open, as in #6112; the next Ctrl+Q ends it.
  4. `kill -TERM` during a recording: the app ends at once, without a question.
- **Tests:** 86 tests of the suites this touches ran on 49aa5710d: 84 pass, 1 is skipped and 1 fails, `testAFolderKeyShowsTheFolderInAWindowOfOneColumnAndKeepsTheChatBesideTheListOfTwo`. It fails without this change too, in 4 of 6 runs of that test alone. `StartChatWindowsTests` checks that the main window and a chat's own window both ask before the app quits, `StartClosingTests` checks the X. `testForwardingToAnotherChatKeepsTheHiddenNamesAndAClosedPickerKeepsTheMessages` failed in some earlier runs, without this change too. `StartFailureTests` and `StartScaleTests` were run apart from `StartChatWindowsTests`, whose app keeps running after it and makes them fail, without this change too.
- **What I didn't test:** Windows and the Mac; Quit in the tray menu, because this desktop has no tray, and the restart for an update, both of which go through the same call; a round video message. The suites that need the helper programs (`ScreensTests`, `LottieHooksTests`, `PictureHelperTests`, `CodeColoursTests`, `StartStoriesTests`, `AccountMediaTests`) compile but weren't run; only their setup changed. Two tests in `CallsTests.swift` whose platform setup is shorter can't get that far here: the outgoing call doesn't start in this environment, without this change too. While the passcode lock is on, quitting doesn't ask, as closing a chat's window doesn't.

- [x] I confirm that I ran the full app with this change and saw that it works, or, for tests, tools and documents only, that I ran or checked what I changed.
