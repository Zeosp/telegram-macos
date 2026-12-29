<!-- claude-projects-attribution: {"github_login":"Zeosp"} -->

Launch task: #3882, what a person can't do yet in the Linux and Windows app ([claim](https://github.com/TelegramMessenger/telegram-macos/issues/3882#issuecomment-8168426503)).

## Key change

A story that is being made is kept in the story drafts when the app ends without asking. After the next start it is in the drafts menu of New Story, with its caption and changes.

This covers the X of the window while the passcode lock is on, a system shutdown, and the end of the session.

## Reason

#6869 asks before quitting, but these ways out can't ask: behind the lock nothing of the account may show, and a shutdown doesn't wait. The story was lost, and there was no draft.

## Architecture

- **Shared part:** `StoryCreationSession` saves the draft on the application's `willTerminate`, with the code that "Save Draft" uses. It does so by the same rule as the question on quitting (`ui.unsaved`), so an untouched photo makes no draft. A story opened from a draft replaces that draft.
- **Discard stays discard:** `AppQuit.isAgreed` is set when the person went through the questions on quitting. Then nothing is saved. While the app is locked it asks nothing, so it doesn't count as agreed.
- **Platform step:** none. All systems post `willTerminate`.
- **Swift lines:** 48 added, 51 removed. The removed ones repeated each other in the same file: showing a collage, and going on with a video or staying on its frame.

## Screenshot/video result (before/after)

### Before

A story, then `SIGTERM` and a new start. No story and no drafts menu:

![The story is gone after a restart](https://raw.githubusercontent.com/Zeosp/telegram-macos/8e981b51adbf8df4d02769afea1f287a532a67da/draft-before.png)

### After

The same steps. The drafts menu is there, and the draft opens with its caption:

![The story is in the drafts after a restart](https://raw.githubusercontent.com/Zeosp/telegram-macos/8e981b51adbf8df4d02769afea1f287a532a67da/draft-after.png)

## Confirmation

- **System and commit:** Ubuntu 24.04 x86-64 (X11, openbox), the full app with the sample account, before and after on `loom` at 6884dfa84 plus #6798 and #6869, with the public engine branch `loom-macos-pin` at ab2c2ee06f. I used that commit because the later Loom pin (since d23303525) doesn't give a working window in my Linux build. The full app was not run on 121003c17, which this branch starts from. The quit function of #6974 was in my build for steps 1 to 3 in their last run, with its own question about the export replaced by "no".
- **What I did in the app:**
  1. New Story, a photo, a caption, `kill -TERM`, a new start. Before: nothing is left. After: the draft is there and opens with the caption.
  2. A 50-second video with a caption, Ctrl+L, the X of the window. Before: with a photo, nothing is left. After: the video is in the drafts.
  3. Ctrl+Q and "Discard": the app ends and there is no new draft. Ctrl+Q, Escape and then `kill -TERM`: the draft is there.
  4. A photo without changes, `kill -TERM`: no new draft.
  5. Opened a draft, changed the caption, `kill -TERM`: one draft, with the new caption.
  6. For the lines I folded: changed the brightness of a video and applied it, opened a collage grid and closed it.
- **Tests:** `StartStoriesTests`, `StartClosingTests` and `StartChatWindowsTests`, 8 of 8 pass on the commit above; the last two again with the quit function of #6974. The rest of the suites weren't run. No new test: the tests here have no way to put a photo into the story editor of the running app.
- **What I didn't test:** Windows and the Mac, and a real shutdown of the system; `SIGTERM` stands for it. A recording that is still running and a collage that isn't full yet can't be a draft, so they are still lost.

- [x] I confirm that I ran the full app with this change and saw that it works, or, for tests, tools and documents only, that I ran or checked what I changed.
