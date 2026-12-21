# Note App — Feature Map

The single source of truth for what the app does, what state each feature is in, and which tests prove it. Read this before starting any work. Update it in the same change as the code.

## How to use this map

- **Status values:** `Planned` → `In progress` → `Done` (or `Blocked: <reason>`)
- A feature is `Done` only when every behavior below is checked and the full suite passes with the ios-test-runner skill.
- Each behavior is one TDD cycle, so it gets one test. Put the test name next to the behavior when you write it.
- Each feature lives in its own Swift package module (see "Module") with its own test target. Run one feature's tests with that module's test target, e.g. `swift test --package-path Packages/Tags`, or `xcodebuild test -scheme <Module>` on a simulator.
- Feature modules import only `NoteCore`, never each other. Shared logic moves down into `NoteCore`; the app target wires features together.
- **Performance:** a feature with a "Performance" list gets those tests too, written first like any behavior. They are XCTest performance tests in the `PerformanceTests` test plan (Release, debugger detached, 10,000-note fixture). On the simulator a test fails if it is more than 15% slower than its baseline. The device budgets apply to Release builds on a real device before a release. Put the test name next to each line.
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

**Performance** (`PerformanceTests`):
- [ ] Cold launch to a new note with the keyboard ready, measured with `XCTOSSignpostMetric.applicationLaunch` plus our own launch-to-first-note signpost (device budget: under 400 ms). *Now:* `scripts/check-launch-budget.sh` times a plain simulator launch to the first drawn frame against a fixed 400 ms (about 525 ms since search loads on demand), and `testMeasureLaunchToFirstFrame()` records the XCTest launch metric with no baseline. Neither follows the new rule yet; see "Performance rework" below
- [x] Typing never waits on saving: autosave is debounced and runs off the main thread (always true, any hardware) · `typingNeverSavesOnTheMainContext()`, `savingRunsOffTheMainThread()`, `typingDoesNotSaveBeforeOneSecondPause()`, `eachKeystrokeRestartsTheOneSecondWait()`
- [ ] *Now (old fixed limits, to be converted):* keystroke, open and create under 16 ms with 10,000 notes · `testTypingStaysUnderOneFrameWithTenThousandNotes()`, `testOpeningANoteStaysUnderOneFrameWithTenThousandNotes()`, `testCreatingANewNoteStaysUnderOneFrameWithTenThousandNotes()`, `testMeasureTypingAHundredKeystrokes()`


## F02 — Notes list
**Status:** Done · **Depends on:** F00
**Module:** `NotesList`  
**Unit test suite:** `NotesListTests` · **Key types:** `NotesListViewModel`

- [x] Notes are sorted by last edited, newest first · `notesAreSortedByLastEditedNewestFirst()`
- [x] Each row shows the title, a short preview and the last-edited date · `rowShowsTitlePreviewAndLastEditedDate()`, `previewSkipsTheTitleLineAndIsCutToOneHundredCharacters()`
- [x] Swipe to delete removes a note · `swipeToDeleteRemovesTheNote()`, `testSwipeToDeleteRemovesTheRow()`
- [x] An editing note moves to the top of the list · `editingANoteMovesItToTheTop()`

**Performance** (`PerformanceTests`):
- [x] Scrolling the list with 10,000 notes has no visible hitches (device budget: hitch rate under 5 ms/s) · `testScrollingTenThousandNotesHasNoHitches()` with a stored Xcode baseline (2.58 s, run-to-run variation 0.02%; checked that a too-fast baseline fails). The simulator doesn't report hitch counts, so the 5 ms/s rate is read on a real iPhone. Baseline still uses Xcode's default 10% limit; moves to 15% in the rework
- [ ] Opening the list with 10,000 notes stays within memory baseline (`XCTMemoryMetric`)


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

**Performance** (`PerformanceTests`):
- [ ] A toolbar tap applies its edit to a 10,000-word note within one frame (device budget: 16 ms). *Now:* fixed 16 ms limit on a 160 KB note · `testToolbarTapOnALongNoteStaysUnderOneFrame()`, `testMeasureToolbarTapsOnALongNote()`; no baseline yet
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

**Performance** (`PerformanceTests`):
- [ ] Each dictation update is inserted within one frame (device budget: 16 ms). *Now:* fixed 16 ms limit on a 140 KB note · `testDictationUpdateOnALongNoteStaysUnderOneFrame()`; no baseline yet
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


**Performance** (`PerformanceTests`):
- [ ] Hashtag parsing on a 10,000-word note doesn't delay typing (device budget: 16 ms per edit). *Now:* no test yet; parsing runs after each save on the background saver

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
- [x] The search bar loads only when the search button is tapped, which keeps it off the launch path (about 590 → 525 ms on the simulator) · `testSearchFindsANoteAsYouType()`, `testClosingSearchReturnsToTheFullList()`

**Performance** (`PerformanceTests`):
- [ ] Results update within 50 ms of a keystroke with 10,000 notes (device budget). *Now:* slowest keystroke about 16 ms with a fixed 50 ms limit · `testSearchUpdatesWithin50MillisecondsWithTenThousandNotes()`, `testMeasureSearchKeystrokeWithTenThousandNotes()`; no baseline yet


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

**Performance** (`PerformanceTests`):
- [ ] Importing 1,000 files takes under 5 seconds and shows progress (device budget). *Now:* about 0.7 s with a fixed 5 s limit · `testImportingAThousandFilesTakesUnderFiveSecondsWithProgress()`; no baseline yet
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

**Performance** (`PerformanceTests`):
- [ ] Exporting 1,000 notes takes under 5 seconds and shows progress (device budget). *Now:* about 0.5 s with a fixed 5 s limit · `testExportingAThousandNotesTakesUnderFiveSecondsWithProgress()`; no baseline yet

**Known limits (v1):** tags are written in alphabetical order, so a file whose tags were in another order comes back sorted. Front matter with keys other than `tags` is kept in the body as-is and its tags are not read.


---

## Performance rework (proposed, waiting for Daren's OK)

The new performance rules (15% regression check against baselines on the simulator, fixed budgets only on a real device) need these changes. No tests are written until Daren approves.

1. **One place for performance tests.** Xcode ignores stored baselines for Swift package test targets run from the command line, so the 15% rule can't work there. Move every package performance test into a new `FeaturePerformanceTests` test target in the app project (it links the feature packages and `NoteCoreTestSupport`), and remove the `*PerformanceTests` targets from the packages.
2. **Measure, don't assert milliseconds.** Each test uses `measure(metrics:)` with `XCTClockMetric`, `XCTOSSignpostMetric` or `XCTMemoryMetric`. The fixed 16 ms, 50 ms and 5 s assertions go away. Progress reporting for import and export stays as a plain unit test.
3. **Startup signposts.** Wrap our startup code in an `os_signpost` interval from `App.init` to the first drawn note frame, and add a UI performance test measuring `XCTOSSignpostMetric.applicationLaunch` plus that interval. `scripts/check-launch-budget.sh` stops being a simulator gate and becomes the real-device Release check for the 400 ms budget.
4. **PerformanceTests plan settings.** A `NoteAppPerformance` scheme runs the plan in Release with the debugger detached, against the 10,000-note `SeededNoteStore` fixture.
5. **Baselines.** Record baselines on Daren's Mac (M1 Max, iPhone 18 Pro simulator) with a 15% limit in their own commit, explaining why. `scripts/write-baseline.py` writes them.
6. **New tests the map now asks for:** list memory with 10,000 notes (F02), and hashtag parsing on a 10,000-word note (F05).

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
- 2026-12-21 — F06 Search: the search bar now loads on demand from a search button. New UI test passes.
- 2026-12-21 — Brought in the project's Performance checklist (device budgets, 15% simulator baseline rule) for F01–F06, F08, F09 and proposed the performance rework. No status changes.
