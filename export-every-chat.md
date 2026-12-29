<!-- claude-projects-attribution: {"github_login":"Zeosp"} -->

Launch task: #3882, what a person can't do yet in the Linux and Windows app ([claim](https://github.com/TelegramMessenger/telegram-macos/issues/3882#issuecomment-8172333049)).

## Key change

Export Telegram Data loads the whole chat list, with the archive, before it starts. If the list can't be loaded, the export ends with "Could not load all chats" and leaves no folder behind.

## Reason

The export took the chats that were already in the local database. Without chat folders, the older chats are loaded only while a person scrolls the chat list. After a fresh sign-in the export held the first pages of the list, left out the rest and still ended as a success, so nobody could see that the copy was incomplete.

## Architecture

- **Shared code:** `loadWholeChatList` in `ChatExport` watches the latest gap of a chat list (`allChatListHoles`) and shows a small chat list view at it. The engine fills the gaps that a view shows, as it does while scrolling, so there is no new request. The next gap follows until none is left, first for the main list, then for the archive.
- **Waiting:** the wait ends 60 seconds after the last page that arrived, or at once when the export is cancelled. The window shows "Preparing…" meanwhile.
- **When:** only if at least one kind of chats is chosen, and before the export folder is made.
- **Postbox:** `TelegramEngine` has no function that loads the rest of a chat list, so this adds one function that uses `Postbox`, next to the existing uses in this package (#6891). It can move behind the engine as it is.
- **Platform step:** none.
- **Swift lines:** 49 added, 49 removed. The room comes from initialisers and getters of the same files and from the two lists of "Miscellaneous data", which now drop a missing file in one expression.

## Screenshot/video result (before/after)

The account has 341 groups, 141 of them are loaded on this computer.

### Before

141 of 141, and the export ends as a success:

![The export takes 141 chats](https://raw.githubusercontent.com/Zeosp/telegram-macos/a62b6142d224f05e294a6e263d6ac7ec4d9766ab/export-before.png)

### After

341 of 341:

![The export takes all 341 chats](https://raw.githubusercontent.com/Zeosp/telegram-macos/a62b6142d224f05e294a6e263d6ac7ec4d9766ab/export-after.png)

The server doesn't answer:

![Could not load all chats](https://raw.githubusercontent.com/Zeosp/telegram-macos/a62b6142d224f05e294a6e263d6ac7ec4d9766ab/export-failed.png)

## Confirmation

- **System and commit:** Ubuntu 24.04 x86-64 (X11, openbox), the full app with the sample account, before and after on `loom` at 6884dfa84 plus my merged changes, with the public engine branch `loom-macos-pin` at ab2c2ee06f. The later Loom pin gives no working window in my Linux build, so the full app was not run on the commit this branch starts from.
- **The server was a stand-in:** the sample account has no server. For this test only, I put 140 more groups and a gap below them into it, and code that answers a shown gap with 50 older groups after 0.7 seconds, as a server page does. That code is not in this branch. A real account was not exported.
- **What I did in the app:** Settings, Data and Storage, Export Telegram Data, private groups only, no media, no encryption, HTML.
  1. Before: the older groups stay unloaded after the start. The export has 141 chat folders and ends as a success.
  2. After: four pages arrive, the export has 341 chat folders, and `chats.html` lists all of them.
  3. After, with the stand-in switched off: "Preparing…", and after a minute "Could not load all chats". No folder is left.
- **Tests:** `ChatExportRunTests` 23 of 23, with a new case that fills the main list and the archive page by page, and that ends when nothing arrives or when the export is cancelled. The other suites weren't run. The Loom test of the failure texts got one line for the new text; I didn't run it.
- **What I didn't test:** Windows, the Mac, and an export of a real account.

- [x] I confirm that I ran the full app with this change and saw that it works, or, for tests, tools and documents only, that I ran or checked what I changed.
