<!-- claude-projects-attribution: {"github_login":"Zeosp"} -->

Launch task: #3882, what a person can't do yet in the Linux and Windows app ([claim](https://github.com/TelegramMessenger/telegram-macos/issues/3882#issuecomment-8169355490)).

## Key change

A voice message that is being recorded is kept in its chat when the app ends without asking. After the next start the chat opens with it, paused: it can be heard, continued, sent or deleted, as in the phone apps.

This covers the X of the window while the passcode lock is on, a system shutdown, and the end of the session.

## Reason

A typed message is kept as a draft of the chat, a recorded one was lost. #6798 asks before quitting, but these ways out can't ask.

## Architecture

- **Recorder:** `VoiceRecorder.finished` pauses and gives the finished recording. `restore` puts it back, goes on with its encoder and computes the waveform from the sound, so nothing else has to be stored.
- **Storage:** `ChatRecordingAudioState` stores it with `engine.resources.storeResourceData`, so it is encrypted like other media. The id is made of the chat, the topic and view-once. It is removed when the chat takes it back, and signing out removes it with the media of the account. For a secret chat nothing is stored. The working file of the recorder is deleted at the same moment.
- **Chat:** A trim that was set is applied. `ChatController.saveBeforeLeaving`, which already saves the typed draft, keeps the recording; opening the chat takes it.
- **Discard stays discard:** nothing is kept when the person agreed to it on quitting (`AppQuit.isAgreed` from #7009).
- **The other side:** a recording that came back sends no "recording voice" until the person goes on with it.
- **Platform step:** none.
- **Swift lines:** 148 added, 152 removed. `ManagedAudioRecorder` had a function for each function of `VoiceRecorder`, which only passed the call on; now the state calls the recorder through `perform` and `query`. The two places that finish a trim share their check.

## Screenshot/video result (before/after)

### Before

A recording in the chat, `SIGTERM`, a new start and the same chat. The recording is gone:

![The recording is gone after a restart](https://raw.githubusercontent.com/Zeosp/telegram-macos/c89ac4f71f904723dc41c07d326dd8a0a38c5c3d/voice-before.png)

### After

The same steps. The recording is there, paused:

![The recording is in the chat after a restart](https://raw.githubusercontent.com/Zeosp/telegram-macos/c89ac4f71f904723dc41c07d326dd8a0a38c5c3d/voice-after.png)

## Confirmation

Steps 1 and 3 and view-once were repeated after the storage was changed. The stored file starts with the mark of the encrypted media (`TGMBENC1`) and the working file is gone. Steps 2 (sending), 4, 5 and 6 were done with the first version, which kept a file.

- **System and commit:** Ubuntu 24.04 x86-64 (X11, openbox), the full app with the sample account, before and after on `loom` at 6884dfa84 plus #6798, #6869 and #7009, with the public engine branch `loom-macos-pin` at ab2c2ee06f. The later Loom pin gives no working window in my Linux build, so the full app was not run on the commit this branch starts from. The microphone was a test tone of PulseAudio.
- **What I did in the app:**
  1. Recorded in a chat, `kill -TERM`, a new start, the same chat. Before: nothing is left. After: the recording is there, paused, with its waveform.
  2. Went on with it from 6 to 12 seconds, paused, set view-once, `kill -TERM`: it came back with 12 seconds. Sent it: a voice message of 12 seconds is in the chat, and nothing is left in the storage.
  3. Recorded, Ctrl+L, the X of the window: the recording is back after the next start.
  4. Trimmed it, set view-once, `kill -TERM`: it came back trimmed and with view-once on.
  5. Ctrl+Q and "Discard": the app ends and nothing is kept. Opening another chat still asks before it discards.
  6. A start in which the chat wasn't opened: the recording stays for the next time.
- **Tests:** `VoiceRecordingTests` 50 of 50, with a case that finishes, restores, trims and continues a recording. `DraftTests` passes and now checks that a secret chat keeps nothing, that a recording is taken back once and is then gone, and that signing out removes the media storage. `StartClosingTests` 2 of 2. The other suites weren't run. The tests of `MediaRecorderTests` that I changed only call the recorder in the new way; I didn't run them.
- **Open:** `StartChatWindowsTests` sometimes fails with "the account is not open" when it runs in the same process after `DraftTests` with my new lines: 4 of 16 runs. Alone it passed, and after `DraftTests` without my lines it passed 4 of 4. So my new test lines are the likely trigger. I haven't found the cause yet and am looking for it.
- **What I didn't test:** Windows and the Mac, where the recorder uses `TGOggOpusWriter`, and a real shutdown of the system; `SIGTERM` stands for it. Secret chats and signing out are covered by the test only, the sample account has no secret chat. A round video that is being recorded is still lost.

- [x] I confirm that I ran the full app with this change and saw that it works, or, for tests, tools and documents only, that I ran or checked what I changed.
