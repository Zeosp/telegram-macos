<!-- claude-projects-attribution: {"github_login":"Zeosp"} -->

Launch task: #3882, what a person can't do yet in the Linux and Windows app ([claim](https://github.com/TelegramMessenger/telegram-macos/issues/3882#issuecomment-8169355490)).

## Key change

A voice message that is being recorded is kept in its chat when the app ends without asking. After the next start the chat opens with it, paused: it can be heard, continued, sent or deleted, as in the phone apps.

This covers the X of the window while the passcode lock is on, a system shutdown, and the end of the session.

## Reason

A typed message is kept as a draft of the chat, a recorded one was lost. #6798 asks before quitting, but these ways out can't ask.

## Architecture

- **Recorder:** `VoiceRecorder.keep` pauses and writes a finished Ogg file. `restore` puts such a file back, goes on with its encoder and computes the waveform from the sound, so nothing else has to be stored.
- **Chat:** `ChatRecordingAudioState` keeps the file in the folder of the account, one per chat and topic. View-once is part of its name. A trim that was set is applied. `ChatController.saveBeforeLeaving`, which already saves the typed draft, keeps the recording; opening the chat takes the file.
- **Discard stays discard:** nothing is kept when the person agreed to it on quitting (`AppQuit.isAgreed` from #7009).
- **The other side:** a recording that came back sends no "recording voice" until the person goes on with it.
- **Platform step:** none.
- **Swift lines:** 110 added, 113 removed. `ManagedAudioRecorder` had a function for each function of `VoiceRecorder`, which only passed the call on; now the state calls the recorder through `perform` and `query`. The two places that finish a trim share their check.

## Screenshot/video result (before/after)

### Before

A recording in the chat, `SIGTERM`, a new start and the same chat. The recording is gone:

![The recording is gone after a restart](https://raw.githubusercontent.com/Zeosp/telegram-macos/c89ac4f71f904723dc41c07d326dd8a0a38c5c3d/voice-before.png)

### After

The same steps. The recording is there, paused:

![The recording is in the chat after a restart](https://raw.githubusercontent.com/Zeosp/telegram-macos/c89ac4f71f904723dc41c07d326dd8a0a38c5c3d/voice-after.png)

## Confirmation

- **System and commit:** Ubuntu 24.04 x86-64 (X11, openbox), the full app with the sample account, before and after on `loom` at 6884dfa84 plus #6798, #6869 and #7009, with the public engine branch `loom-macos-pin` at ab2c2ee06f. The later Loom pin gives no working window in my Linux build, so the full app was not run on the commit this branch starts from. The microphone was a test tone of PulseAudio.
- **What I did in the app:**
  1. Recorded in a chat, `kill -TERM`, a new start, the same chat. Before: nothing is left. After: the recording is there, paused, with its waveform.
  2. Went on with it from 6 to 12 seconds, paused, set view-once, `kill -TERM`: it came back with 12 seconds. Sent it: a voice message of 12 seconds is in the chat, and no file is left behind.
  3. Recorded, Ctrl+L, the X of the window: the recording is back after the next start.
  4. Trimmed it, set view-once, `kill -TERM`: it came back trimmed and with view-once on.
  5. Ctrl+Q and "Discard": the app ends and nothing is kept. Opening another chat still asks before it discards.
  6. A start in which the chat wasn't opened: the recording stays for the next time.
- **Tests:** `VoiceRecordingTests` 50 of 50, with a new case that keeps, restores, trims and continues a recording. `StartClosingTests`, `DraftTests` and `StartChatWindowsTests` 4 of 4. The other suites weren't run. The tests of `MediaRecorderTests` that I changed only call the recorder in the new way; I didn't run them.
- **What I didn't test:** Windows and the Mac, where the recorder uses `TGOggOpusWriter`, and a real shutdown of the system; `SIGTERM` stands for it. A round video that is being recorded is still lost.

- [x] I confirm that I ran the full app with this change and saw that it works, or, for tests, tools and documents only, that I ran or checked what I changed.
