<!-- claude-projects-attribution: {"github_login":"Zeosp"} -->

Launch task: #3882, what a person can't do yet in the Linux and Windows app ([claim](https://github.com/TelegramMessenger/telegram-macos/issues/3882#issuecomment-8166152033)).

## Key change

An unfinished story is no longer lost. Quitting the app asks first, and after the passcode lock the editor is still there with the picture, the caption and the changes.

While the app is locked, the editor's video and sound stop. A recording that is running ends and its take is kept, the camera turns off, and it comes back after unlocking if it was on.

## Reason

The story editor never told the app that it holds unsaved work. Its own X asks, but Ctrl+Q closed the app at once, and the lock closed the editor for good. The lock can come by itself after the auto-lock time, so a story could disappear while the person was away.

## Architecture

- **Shared part:** the editor reports unfinished work through `ui.unsaved`, as the other screens do. Quitting (#6798) and the lock already act on it. An empty editor and a picture without changes don't count, by the same rule as the editor's X.
- **Why the session follows the lock:** the lock now hides the editor instead of closing it, so without this a video would go on playing and the camera would go on running behind the lock screen. `StoryCreationSession` listens to `isPasscodeLocked` for that.
- **Platform step:** none. Linux, Windows and the Mac share this code.
- **Swift lines:** 42 added, 43 removed. The removed ones repeated each other in the same file: resuming a preview, ending a save, choosing the video source.

## Screenshot/video result (before/after)

### Before

A story with a caption, then the same window after Ctrl+L and the passcode. The editor is gone:

![The story is gone after unlocking](https://raw.githubusercontent.com/Zeosp/telegram-macos/966422f92e5c2a66f8e828fc2b5a774181341189/story-before.png)

### After

The same steps:

![The story is still there after unlocking](https://raw.githubusercontent.com/Zeosp/telegram-macos/966422f92e5c2a66f8e828fc2b5a774181341189/story-after.png)

Ctrl+Q with that story. Before, the app closed at once:

![The app asks before it quits](https://raw.githubusercontent.com/Zeosp/telegram-macos/966422f92e5c2a66f8e828fc2b5a774181341189/story-quit.png)

The overlapping text in the question comes from this Linux build's layout, not from this change.

## Confirmation

- **System and commit:** Ubuntu 24.04 x86-64 (X11, openbox), the full app with the sample account, before and after on `loom` at 6884dfa84 plus #6798, with the public engine branch `loom-macos-pin` at ab2c2ee06f. I used that commit because the later Loom pin (since d23303525) doesn't give a working window in my Linux build. The three changed files are the same there and on the `loom` this branch starts from, a99512dc9, but the full app was not run on a99512dc9.
- **What I did in the app:**
  1. New Story, a photo, a caption, Ctrl+Q. Before: the app ends. After: it asks; Escape returns to the story.
  2. The same story, Ctrl+L, the passcode. Before: the editor is gone. After: the photo and the caption are there, and Ctrl+Q asks again.
  3. A 50-second video with sound and a caption, locked while it played: the app's sound goes from playing to silent, and stays paused after unlocking. The video and the caption are there. "Discard" on Ctrl+Q then ends the app.
  4. An empty editor: Ctrl+Q ends the app without a question.
- **Tests:** `StartStoriesTests`, 5 of 5 pass on 6884dfa84 plus #6798 with this change. The Loom tests of the editor ran in the Linux `LoomDesktop --test`, on a copy with the `telegram:` imports pointed at their files: 76 of 83 pass, with the new one, "a story counts as unsaved from the first change until it is closed". The other 7 fail in the same way without this change (75 of 82). The rest of the suites weren't run.
- **What I didn't test:** Windows and the Mac. The camera, a recording and a video note during the lock: the machine I test on has no camera, so that part is only read and compiled.

- [x] I confirm that I ran the full app with this change and saw that it works, or, for tests, tools and documents only, that I ran or checked what I changed.
