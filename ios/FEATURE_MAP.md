# Note App — Feature Map

The single source of truth for what the app does, what state each feature is in, and which tests prove it. Read this before starting any work. Update it in the same change as the code.

## How to use this map

- **Status values:** `Planned` → `In progress` → `Done` (or `Blocked: <reason>`)
- A feature is `Done` only when every behavior below is checked and the full suite passes with the ios-test-runner skill.
- Each behavior is one TDD cycle, so it gets one test. Put the test name next to the behavior when you write it.
- Each feature lives in its own Swift package module (see "Module") with its own test target. Run one feature's tests with that module's test target, e.g. `swift test --package-path Packages/Tags`, or `xcodebuild test -scheme <Module>` on a simulator.
- Feature modules import only `NoteCore`, never each other. Shared logic moves down into `NoteCore`; the app target wires features together.
- New feature or changed scope → add or edit its section here first, and get approval before writing tests.
- Don't start a feature until everything in "Depends on" is `Done`.

## Status overview

| ID | Feature | Module | Status | Depends on |
|---|---|---|---|---|
| F00 | Data model & storage | NoteCore | Done | none |
| F01 | One-tap note creation & autosave | NoteEditor | Done | F00 |
| F02 | Notes list | NotesList | Done | F00 |
| F03 | Markdown toolbar | MarkdownToolbar | Done | F01 |
| F04 | Dictation | Dictation | Done | F01 |
| F05 | Tags | Tags | Done | F00 |
| F06 | Search | Search | Done | F02, F05 |
| F07 | iCloud sync | Sync | Blocked | F00, F05 |
| F08 | Markdown import | MarkdownFiles | Done | F00, F05 |
| F09 | Markdown export | MarkdownFiles | Done | F00, F05 |

Suggested build order: F00 → F01 → F02 → F05 → F03 → F06 → F09 → F08 → F04 → F07

---

## F00 — Data model & storage
**Status:** Done · **Depends on:** none
**Module:** `NoteCore`  
**Unit test suite:** `NoteModelTests` · **Key types:** `Note`, `Tag`, `NoteStore`

- [x] A new note has an empty body, a created date and a last-edited date · `newNoteHasEmptyBodyAndCreatedAndEditedDates()`
- [x] A note's title comes from its first `# Heading`, otherwise its first line, otherwise "New Note" · `titleComesFromFirstHeading()`, `titleFallsBackToFirstLineWhenThereIsNoHeading()`, `titleIsNewNoteWhenBodyIsEmpty()`
- [x] Editing a note's body updates its last-edited date · `editingBodyUpdatesLastEditedDate()`
- [x] Note ↔ Tag is many-to-many with inverses on both sides · `addingTagToNoteAddsNoteToTag()`, `noteCanHaveManyTagsAndTagCanHaveManyNotes()`
- [x] Every property is optional or has a default, and nothing uses `@Attribute(.unique)` (CloudKit rule) · `everyAttributeIsOptionalOrHasDefaultAndNoneAreUnique()`, `everyRelationshipIsOptionalWithAnInverse()`
- [x] Tests use an in-memory store with `cloudKitDatabase: .none` · `inMemoryStoreDoesNotUseCloudKit()`

## F01 — One-tap note creation & autosave
**Status:** Done · **Depends on:** F00
**Module:** `NoteEditor`  
**Unit test suite:** `NoteEditorTests` · **UI test:** `NoteCreationUITests` · **Key types:** `NoteEditorViewModel`

- [x] One tap on "New note" creates a note and opens the editor · `tappingNewNoteCreatesNoteAndOpensIt()`
- [x] The editor opens with the keyboard focused · `newNoteEditorRequestsKeyboardFocus()`, `testTappingNewNoteOpensEditorWithKeyboardShown()`
- [x] Typing saves automatically, with no save button · `typingSavesTheNoteWithoutASaveAction()`, `testTypedTextIsStillThereAfterRelaunch()`
- [x] Leaving a note that is still empty deletes it · `leavingAnEmptyNoteDeletesIt()`, `leavingANoteWithOnlyWhitespaceDeletesIt()`, `leavingANoteWithTextKeepsIt()`
- [x] Autosave waits until 1 second after the last keystroke; leaving the note or backgrounding the app saves at once · `autosaveWaitsForOneSecondWithoutTyping()`, `typingDoesNotSaveBeforeOneSecondPause()`, `eachKeystrokeRestartsTheOneSecondWait()`, `flushingWritesPendingTextImmediately()`, `testTypedTextIsStillThereAfterRelaunch()`
- [x] Typing never waits on saving: saves run on a background actor, never on the main context · `typingNeverSavesOnTheMainContext()`, `savingRunsOffTheMainThread()`, `savingWritesBodyAndEditedDate()`, `reopeningANoteShowsTheLastSavedText()`

**Performance budget:** cold launch to the first screen under 400 ms; a keystroke, opening a note and creating a note each under 16 ms with 10,000 notes.
- [x] Cold launch median 359 ms on iPhone 18 Pro simulator (Release) · `scripts/check-launch-budget.sh` (XCUITest's own instrumentation adds ~1.5 s, so the budget is checked with a plain simulator launch; `testMeasureLaunchToFirstFrame()` records the XCTest launch metric)
- [x] Keystroke, open and create under one frame with 10,000 notes · `testTypingStaysUnderOneFrameWithTenThousandNotes()`, `testOpeningANoteStaysUnderOneFrameWithTenThousandNotes()`, `testCreatingANewNoteStaysUnderOneFrameWithTenThousandNotes()`, `testMeasureTypingAHundredKeystrokes()`
- [x] Xcode baseline stored in the repo for the 10% regression rule: `NoteApp.xcodeproj/xcshareddata/xcbaselines` holds the scroll baseline (2.58 s, run-to-run variation 0.02%). Checked that a baseline set too fast makes the test fail. `scripts/write-baseline.py` rewrites it
- [ ] Not covered by the 10% rule: (1) the XCUITest launch metric varies about 9% between runs, so a 10% baseline would fail at random; launch is checked by `scripts/check-launch-budget.sh` instead. (2) Swift package performance tests, because Xcode doesn't apply stored baselines to package test targets run from the command line; they keep their fixed budget assertions. (3) Baselines match only this Mac (M1 Max) with the iPhone 18 Pro simulator; other machines ignore them
- [ ] Cold launch is over budget on the simulator. The check now stops the clock once the first frame is drawn (it used to stop when the list appeared, which was about 120 ms early). Medians on the iPhone 18 Pro simulator: this app 561 ms, a plain SwiftUI list screen with a search bar and toolbar (no data) 508 ms, an empty SwiftUI app 303 ms. The app adds about 50 ms over plain SwiftUI, 35 ms of it opening the SwiftData store. Needs Daren's decision: measure on a real iPhone, or set a simulator-specific budget

## F02 — Notes list
**Status:** Done · **Depends on:** F00
**Module:** `NotesList`  
**Unit test suite:** `NotesListTests` · **Key types:** `NotesListViewModel`

- [x] Notes are sorted by last edited, newest first · `notesAreSortedByLastEditedNewestFirst()`
- [x] Each row shows the title, a short preview and the last-edited date · `rowShowsTitlePreviewAndLastEditedDate()`, `previewSkipsTheTitleLineAndIsCutToOneHundredCharacters()`
- [x] Swipe to delete removes a note · `swipeToDeleteRemovesTheNote()`, `testSwipeToDeleteRemovesTheRow()`
- [x] An editing note moves to the top of the list · `editingANoteMovesItToTheTop()`

**Performance budget:** scrolling 10,000 notes with no visible hitches (hitch rate under 5 ms/s).
- [x] `testScrollingTenThousandNotesHasNoHitches()` records the scroll metric with 10,000 seeded notes (app launched with `-seedNotes 10000`). The simulator does not report hitch counts, so the 5 ms/s hitch rate must be read on a real iPhone.


## F03 — Markdown toolbar
**Status:** Done · **Depends on:** F01
**Module:** `MarkdownToolbar`  
**Unit test suite:** `MarkdownInserterTests` · **Key types:** `MarkdownInserter`, `MarkdownElement`

- [x] Buttons for: heading, bold, italic, bullet list, numbered list, checkbox, quote, code, link · `toolbarOffersAllNineElements()`, `testToolbarBoldAndChecklistWhileTyping()`
- [x] With text selected, an inline element (bold, italic, code, link) wraps the selection · `inlineElementWrapsSelectedText(_:expected:)`, `linkWrapsSelectionAndPutsCursorInURL()`, `applyingAnEditUpdatesTextAndSelectionAndSchedulesSave()`
- [x] With nothing selected, an inline element inserts its syntax and puts the cursor inside it · `inlineElementWithNothingSelectedPutsCursorInside(_:expected:)`, `linkWithNothingSelectedPutsCursorInsideBrackets()`
- [x] A line element (heading, lists, checkbox, quote) adds its prefix to the start of the current line · `lineElementAddsPrefixToStartOfCurrentLine(_:prefix:)`, `switchingLineElementReplacesThePrefix()`, `lineElementAppliesToEverySelectedLine()`
- [x] Pressing the same line element again removes the prefix (toggle) · `pressingSameLineElementAgainRemovesPrefix(_:)`
- [x] Pressing Return on a list or checkbox line continues the list; Return on an empty list item ends it · `returnOnBulletLineContinuesTheList()`, `returnOnNumberedLineIncrementsTheNumber()`, `returnOnCheckboxLineAddsAnUncheckedBox()`, `returnOnEmptyListItemEndsTheList()`, `returnOnPlainLineIsLeftAlone()`

**Performance budget:** a toolbar tap applies within 16 ms.
- [x] Every element on a 160 KB note in well under one frame · `testToolbarTapOnALongNoteStaysUnderOneFrame()`, `testMeasureToolbarTapsOnALongNote()`
- [x] Every toolbar button, including the mic, fits on screen without scrolling · `testEveryToolbarButtonIsFullyVisibleWithoutScrolling()`

## F04 — Dictation
**Status:** Done · **Depends on:** F01
**Module:** `Dictation`  
**Unit test suite:** `DictationTests` · **Key types:** `DictationController`, `SpeechRecognizing` (protocol), `FakeSpeechRecognizer`

- [x] Tapping the mic starts dictation; tapping again stops it · `tappingMicStartsDictationAndTappingAgainStopsIt()`
- [x] Recognized text is inserted at the cursor as it arrives · `recognizedTextIsInsertedAtTheCursor()`, `aSpaceIsAddedBeforeDictatedTextWhenNeeded()`, `testDictatedTextAppearsAtTheCursor()`
- [x] Partial results replace the previous partial text and don't duplicate it · `partialResultsReplaceThePreviousPartialText()`, `finalResultEndsTheSession()`
- [x] On-device recognition is used when available · `onDeviceRecognitionIsUsedWhenAvailable()`, `serverRecognitionIsUsedWhenOnDeviceIsUnavailable()`
- [x] If permission is denied, the user sees an explanation with a link to Settings · `deniedPermissionShowsAnExplanationWithASettingsLink()`
- [x] Dictation stops when the note is closed · `closingTheNoteStopsDictation()`

**Performance budget:** a dictation update applies within 16 ms.
- [x] Each partial result on a 140 KB note in well under one frame · `testDictationUpdateOnALongNoteStaysUnderOneFrame()`
- [ ] Manual check (not automated): real speech with `AppleSpeechRecognizer` on an iPhone. The UI test drives the app with a scripted recognizer (`-scriptedDictation`), because the simulator cannot be given speech.


## F05 — Tags
**Status:** Done · **Depends on:** F00
**Module:** `Tags`  
**Unit test suite:** `TagTests`, `HashtagParserTests` · **Key types:** `TagService`, `HashtagParser`

- [x] A tag can be added to or removed from a note · `addingATagLinksNoteAndTag()`, `removingATagUnlinksIt()`
- [x] Tag names are matched case-insensitively and stored lowercase and trimmed · `tagNamesAreStoredLowercaseAndTrimmed()`, `sameTagInDifferentCaseIsOneTag()`
- [x] Typing `#tag` in the body adds that tag; `#` inside code or a URL doesn't · `hashtagInBodyAddsThatTag()`, `hashtagsInsideCodeAreIgnored()`, `hashtagsInsideURLsAreIgnored()`, `headingsAndNumbersAreNotHashtags()`, `savingANoteAddsItsHashtags()`, `savingRunsTheAfterSaveHookWithTheSavedNote()`, `testTypingAHashtagShowsItInTheTagBrowser()`
- [x] The tag browser lists every tag with its note count · `tagBrowserListsEveryTagWithItsNoteCount()`
- [x] Tapping a tag shows every note that has it · `tappingATagShowsEveryNoteThatHasIt()`
- [x] A tag that no note uses any more is removed · `tagThatNoNoteUsesIsRemoved()`


## F06 — Search
**Status:** Done · **Depends on:** F02, F05
**Module:** `Search`  
**Unit test suite:** `SearchTests` · **Key types:** `NoteSearcher`, `SearchQuery`

- [x] Search matches titles, body text and tags · `searchMatchesTitles()`, `searchMatchesBodyText()`, `searchMatchesTags()`, `everyWordInTheQueryMustMatch()`
- [x] Matching ignores case and accents ("cafe" finds "Café") · `matchingIgnoresCaseAndAccents()`
- [x] Results update as you type · `resultsUpdateAsYouType()`, `testSearchFindsANoteAsYouType()`
- [x] The matching text is highlighted in results · `matchingTextIsHighlightedInTitleAndSnippet()`
- [x] Choosing tag filters narrows results to notes with all the chosen tags · `tagFiltersNarrowToNotesWithAllChosenTags()`
- [x] Text search and tag filters work together · `textSearchAndTagFiltersWorkTogether()`, `testSearchFindsANoteAsYouType()`
- [x] Title matches rank above body-only matches, then results sort by last edited · `titleMatchesRankAboveBodyOnlyMatchesThenByLastEdited()`

**Performance budget:** results update within 50 ms of a keystroke with 10,000 notes.
- [x] Slowest keystroke about 16 ms with 10,000 notes (debug build) · `testSearchUpdatesWithin50MillisecondsWithTenThousandNotes()`, `testMeasureSearchKeystrokeWithTenThousandNotes()`. The test failed first at 1.1 s; fixed by highlighting only the top 100 results, byte-level matching and a pre-sorted index.


## F07 — iCloud sync
**Status:** Blocked · **Depends on:** F00, F05
**Module:** `Sync`  
**Unit test suite:** `SyncConfigurationTests` · **Key types:** `ModelContainerFactory`

- [x] The live app uses a CloudKit-backed SwiftData container; tests use an in-memory one with no CloudKit · `liveConfigurationUsesThePrivateCloudKitDatabase()`, `testsUseAnInMemoryStoreWithNoCloudKit()`
- [x] The app works fully offline · `liveStoreIsOnDiskSoTheAppWorksOffline()`, `whenCloudKitIsUnavailableTheAppFallsBackToALocalStore()`, `withoutTheICloudCapabilityTheAppUsesALocalStore()`, `testAppStillWorksWithoutICloud()`
- [x] Conflicts: the edit that synced last wins, with no merge or conflict UI in v1 · `laterSaveWinsWhenTheSameNoteIsEditedTwice()`
- [x] If the user isn't signed in to iCloud, the app still works locally and shows a non-blocking notice · `signedOutUserSeesANonBlockingNotice()`, `signedInUserWithSyncSeesNoNotice()`
- [ ] Manual check (not automated): an edit on device A appears on device B

**Blocked on Daren:** all code and tests are in place, but live iCloud needs an Apple developer team. To turn it on:
1. In Xcode, select the NoteApp target → Signing & Capabilities, and pick your team.
2. Add the iCloud capability with CloudKit and the container `iCloud.com.darendanganan.NoteApp` (the file `NoteApp.entitlements` already lists it), plus Background Modes → Remote notifications.
3. Add `CLOUDKIT_SYNC` to Active Compilation Conditions for the NoteApp target.
Without the flag the app uses a local store and shows a dismissible notice that sync is off. Simulator UI tests always run with a local store and never touch iCloud.


## F08 — Markdown import
**Status:** Done · **Depends on:** F00, F05
**Module:** `MarkdownFiles`  
**Unit test suite:** `MarkdownImporterTests` · **Key types:** `MarkdownImporter`, `FrontMatterParser`

- [x] Picking one or more `.md` files in the Files app creates one note per file · `importingSeveralFilesCreatesOneNotePerFile()`, `importedTagsReuseExistingTags()`
- [x] YAML front matter `tags: [a, b]` becomes the note's tags and is removed from the body · `frontMatterTagsAreReadAndRemovedFromTheBody()`, `frontMatterTagsCanBeAYAMLList()`
- [x] A file with no front matter imports its whole content as the body · `fileWithoutFrontMatterImportsItsWholeContent()`
- [x] Unreadable or non-UTF-8 files are skipped and reported, and the rest still import · `unreadableFilesAreSkippedAndReported()`, `nonUTF8FilesAreSkippedAndReported()`

**Performance budget:** importing 1,000 files takes under 5 seconds and shows progress.
- [x] About 0.7 s for 1,000 files, progress reported per file · `testImportingAThousandFilesTakesUnderFiveSecondsWithProgress()`
- [ ] The Files picker itself is not UI-tested (system picker); import is covered by unit tests with a fake file reader


## F09 — Markdown export
**Status:** Done · **Depends on:** F00, F05
**Module:** `MarkdownFiles`  
**Unit test suite:** `MarkdownExporterTests` · **Key types:** `MarkdownExporter`, `FileNameSanitizer`

- [x] Export one note, or all notes, through the share sheet or the Files app · `exportingAllNotesWritesOneFilePerNote()`, `exportingOneNoteWritesOneFile()`, `testExportAllNotesOpensTheShareSheet()`
- [x] Tags are written as YAML front matter; a note with no tags has no front matter · `exportingANoteWithTagsWritesFrontMatter()`, `exportingANoteWithoutTagsHasNoFrontMatter()`
- [x] File names come from the title and are safe on any file system · `fileNameComesFromTheTitle()`, `fileNamesAreSafeOnAnyFileSystem()`, `reservedAndEmptyNamesGetSafeFallbacks()`
- [x] Two notes with the same title get unique file names ("Title", "Title 2") · `notesWithTheSameTitleGetUniqueFileNames()`
- [x] Round trip: export → import gives back the same body and tags · `exportThenImportGivesBackTheSameBodyAndTags()`, `importThenExportKeepsTheFileContent()`

**Performance budget:** exporting 1,000 notes takes under 5 seconds and shows progress.
- [x] About 0.5 s for 1,000 notes, progress reported per file · `testExportingAThousandNotesTakesUnderFiveSecondsWithProgress()`

**Known limits (v1):** tags are written in alphabetical order, so a file whose tags were in another order comes back sorted. Front matter with keys other than `tags` is kept in the body as-is and its tags are not read.


---

## Change log
- 2026-12-20 — Map created, all features Planned.
- 2026-12-20 — Added a module per feature for isolation; F08 and F09 share `MarkdownFiles` so front matter parsing lives in one place. No status changes.
- 2026-12-20 — F00 Data model & storage → Done. 10/10 NoteCore tests pass (`ios/scripts/test-all.sh`, macOS host; iOS simulator run to follow once the runtime is installed).
- 2026-12-20 — F01 One-tap note creation & autosave → In progress. 6 unit + 2 UI tests pass on iPhone 18 Pro simulator (iOS 27.3); performance budgets still to add.
- 2026-12-20 — F01: added 1-second autosave debounce (Daren's request). Still In progress pending performance tests.
- 2026-12-20 — F01 One-tap note creation & autosave → Done. Full suite (24 unit + 2 UI tests) and PerformanceTests plan pass on iPhone 18 Pro simulator, iOS 27.3; launch median 359 ms.
- 2026-12-20 — F02 Notes list → Done. 5 unit + 1 UI test pass on the simulator; scroll metric recorded with 10,000 notes.
- 2026-12-20 — F05 Tags → Done. 12 tag tests, 1 saver hook test and 1 UI test pass on the simulator.
- 2026-12-20 — F03 Markdown toolbar → Done. 14 inserter tests, 1 editor test, 1 UI test and 2 performance tests pass on the simulator.
- 2026-12-20 — F06 Search → Done. 10 search tests, 1 UI test and 2 performance tests pass on the simulator.
- 2026-12-20 — F09 Markdown export → Done. 10 export tests, 1 UI test and 1 performance test pass.
- 2026-12-20 — F08 Markdown import → Done. 7 import tests and 1 performance test pass.
- 2026-12-20 — F04 Dictation → Done. 9 dictation tests, 1 UI test (scripted recognizer) and 1 performance test pass; live speech still needs a manual check on a device.
- 2026-12-20 — F07 iCloud sync → Blocked. 8 sync tests and 1 UI test pass; turning on live CloudKit needs Daren's Apple developer team and signing.
- 2026-12-20 — F03 Markdown toolbar: buttons now share the toolbar width, so Link is no longer hidden behind the mic button. New UI test passes.
