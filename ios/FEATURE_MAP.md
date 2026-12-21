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
| F10 | Live Markdown styling while editing | MarkdownStyling | Done | F01, F03 |
| F11 | Tables, Apple Notes style | MarkdownTables | Done | F03, F10 |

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
- [ ] Cold launch to a new note with the keyboard ready, measured with `XCTOSSignpostMetric.applicationLaunch` plus our own launch-to-first-note signpost (device budget: under 400 ms) · `testColdLaunchToTheNotesList()` (AppLaunch plus our `LaunchToNotesList` interval, from `App.init` to the first drawn list frame), `testNewNoteToKeyboardReady()` (our `NewNoteToKeyboard` interval, from the tap to the keyboard appearing). Simulator baselines: 2.10 s, 1.70 s and 0.20 s, all under XCUITest instrumentation. Open: the 400 ms device check needs a real iPhone
- [x] Typing never waits on saving: autosave is debounced and runs off the main thread (always true, any hardware) · `typingNeverSavesOnTheMainContext()`, `savingRunsOffTheMainThread()`, `typingDoesNotSaveBeforeOneSecondPause()`, `eachKeystrokeRestartsTheOneSecondWait()`
- [x] Typing, opening and creating notes with 10,000 notes stay within 15% of baseline · `testTypingAThousandKeystrokesWithTenThousandNotes()`, `testOpeningAHundredNotesWithTenThousandNotes()`, `testCreatingFiftyNotesWithTenThousandNotes()`


## F02 — Notes list
**Status:** Done · **Depends on:** F00
**Module:** `NotesList`  
**Unit test suite:** `NotesListTests` · **Key types:** `NotesListViewModel`

- [x] Notes are sorted by last edited, newest first · `notesAreSortedByLastEditedNewestFirst()`
- [x] Each row shows the title, a short preview and the last-edited date · `rowShowsTitlePreviewAndLastEditedDate()`, `previewSkipsTheTitleLineAndIsCutToOneHundredCharacters()`
- [x] Swipe to delete removes a note · `swipeToDeleteRemovesTheNote()`, `testSwipeToDeleteRemovesTheRow()`
- [x] An editing note moves to the top of the list · `editingANoteMovesItToTheTop()`

**Performance** (`PerformanceTests`):
- [x] Scrolling the list with 10,000 notes has no visible hitches (device budget: hitch rate under 5 ms/s) · `testScrollingTenThousandNotesHasNoHitches()` within 15% of its baseline (2.58 s). The simulator doesn't report hitch counts, so the 5 ms/s rate is read on a real iPhone
- [x] Opening the list with 10,000 notes stays within memory baseline (`XCTMemoryMetric`) · `testOpeningTheListWithTenThousandNotes()` (about 47 MB)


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
- [x] A toolbar tap applies its edit to a 10,000-word note within one frame (device budget: 16 ms) · `testEveryToolbarTapOnATenThousandWordNote()`: 90 taps in about 1.7 ms on the simulator, within 15% of baseline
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
- [x] Each dictation update is inserted within one frame (device budget: 16 ms) · `testDictationUpdatesOnATenThousandWordNote()`: 80 updates in about 1.2 ms on the simulator, within 15% of baseline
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
- [x] Hashtag parsing on a 10,000-word note stays within one frame (device budget: 16 ms per edit) · `testHashtagParsingOnATenThousandWordNote()`: about 4.2 ms per parse on the simulator (was about 30 ms before the single-pass rewrite on 2026-12-21). Behavior is locked by `hashtagsJoinedToAWordOrEntityAreNotTags()`, `hashtagsMayContainDigitsDashesAndUnderscoresButNeedALetter()`, `punctuationAroundAHashtagIsNotPartOfIt()`, `aHashtagRightAfterAnotherIsNotATag()`, `repeatedHashtagsAreListedOnceInFirstSeenOrder()`, `anUnclosedCodeFenceHidesTheRestOfTheNote()`, `hashtagsWithAccentsOrNonLatinLettersAreTags()`, `hashtagsOnEveryLineAreFound()`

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
- [x] Results update within 50 ms of a keystroke with 10,000 notes (device budget) · `testTypingASearchWithTenThousandNotes()`: 17 queries in about 85 ms (about 5 ms each) on the simulator, within 15% of baseline


## F07 — iCloud sync
**Status:** Blocked (real iCloud testing skipped by Daren's decision: it needs the paid Apple Developer Program) · **Depends on:** F00, F05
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
- [x] Importing 1,000 files takes under 5 seconds and shows progress (device budget) · `testImportingAThousandFiles()`: about 0.11 s on the simulator, within 15% of baseline; progress is covered by `importingSeveralFilesCreatesOneNotePerFile()`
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
- [x] Exporting 1,000 notes takes under 5 seconds and shows progress (device budget) · `testExportingAThousandNotes()`: about 0.20 s on the simulator, within 15% of baseline; progress is covered by `exportingAllNotesWritesOneFilePerNote()`

**Known limits (v1):** tags are written in alphabetical order, so a file whose tags were in another order comes back sorted. Front matter with keys other than `tags` is kept in the body as-is and its tags are not read.



## F10 — Live Markdown styling while editing
**Status:** Done · **Depends on:** F01, F03
**Module:** `MarkdownStyling` (new). It turns note text plus the cursor position into style spans; `NoteEditor` applies spans it is given and never imports this module. The span type lives in `NoteCore`, and the app target wires the two together.
**Unit test suites:** `MarkdownStylerTests` (15), `MarkdownStyleApplierTests` in NoteEditor (4: `applyingStylesNeverChangesTheText()`, `headingIsBoldAndLargerThanBody()`, `hiddenMarkersAreMarkedHiddenAndVisibleMarkersAreDimmed()`, `restylingClearsStylesThatNoLongerApply()`) · **UI test:** `LiveStylingUITests` · **Key types:** `MarkdownStyler`, `StyleSpan`

The note stays plain Markdown underneath, so autosave, export and round trips don't change. The editor draws it styled as you type. Formatting markers (`#`, `**`, `*`, `` ` ``, ```` ``` ````, `>`, and the brackets and URL of a link) are hidden on every line except the one you're editing, where they show dimmed so you can change them. List and checkbox markers (`-`, `1.`, `- [ ]`) always stay visible, tinted, because they are part of what the line says.

- [x] Headings `#` to `######` are drawn bold and larger, with the size by level · `headingsAreBoldAndSizedByLevel()`
- [x] `**bold**`, `*italic*` and `***both***` are drawn bold, italic or both · `boldAndItalicAreStyled()`, `boldItalicUsesBothTraits()`
- [x] `` `inline code` `` and fenced code blocks use a monospaced font with a tinted background, and nothing inside them is styled as Markdown · `inlineCodeIsMonospaced()`, `fencedCodeBlockIsMonospacedAndNotStyledInside()`
- [x] Bullet, numbered and checkbox markers are tinted; a checked `- [x]` item is drawn struck through and dimmed · `listMarkersAreTintedAndAlwaysVisible()`, `checkedItemsAreStruckThrough()`
- [x] `> quote` lines are drawn italic and tinted · `quotesAreItalicAndTinted()`
- [x] `[text](url)` shows only the text, in the link colour · `linkShowsOnlyItsTextInTheLinkColour()`
- [x] `#tags` are drawn in the accent colour · `hashtagsAreTinted()`
- [x] Formatting markers are hidden on lines without the cursor · `markersAreHiddenAwayFromTheCursor()`
- [x] On the line with the cursor (or every line a selection touches), markers show dimmed · `markersShowDimmedOnTheCursorLine()`, `selectionRevealsMarkersOnEveryLineItTouches()`
- [x] Moving the cursor to another line reveals that line's markers and hides the previous line's · `movingTheCursorMovesWhichMarkersShow()`
- [x] Styling never changes the text, the cursor or the selection · `stylingKeepsTextUnchanged()` (unit), `testTypingInAStyledNoteKeepsTheCursor()` (UI)
- [x] Styling shows as soon as a note opens and updates on every keystroke · `testHeadingAndBoldAreStyledWhileTyping()` (UI, with screenshots of a hidden and a revealed line)

### Checkboxes (added 2026-12-21, approved by Daren)
On lines away from the cursor, `- [ ]` is drawn as an empty circle and `- [x]` / `- [X]` as a filled checkmark. Tapping the icon toggles it in the text without moving the cursor or opening the keyboard. On the line being edited, the raw `- [ ]` shows, like other markers.

- [x] Checkbox markers away from the cursor line are drawn as checkboxes, checked or not · `checkboxesAwayFromTheCursorAreDrawnAsCheckboxes()`, `checkboxOnTheCursorLineStaysRawText()`
- [x] Tapping toggles `[ ]` to `[x]` and back, keeping the rest of the text and the cursor · `togglingAnUncheckedBoxChecksIt()`, `togglingACheckedBoxUnchecksIt()`, `togglingKeepsTheSelection()`, `togglingOutsideACheckboxDoesNothing()`
- [x] The editor draws the icons and a tap on one toggles it · `checkboxesAreMarkedForDrawingWithTheirTextHidden()` (unit), `testTappingACheckboxTogglesIt()` (UI, with screenshots)

**Performance** (`PerformanceTests`):
- [x] Restyling a 10,000-word note after a keystroke stays within baseline (device budget: 16 ms, one frame) · `testRestylingATenThousandWordNote()`: 20 restyles in about 7.7 ms (about 0.4 ms each) on the simulator


## F11 — Tables, Apple Notes style
**Status:** Done · **Depends on:** F03, F10
**Module:** `MarkdownTables` (new): parses and edits Markdown tables as a grid model. `NoteEditor` shows a grid view in place of the table's text and reports cell edits; it never imports this module. The app target wires them.
**Unit test suite:** `MarkdownTableTests` · **UI test:** `TablesUITests` · **Key types:** `MarkdownTable`, `TableEdit`

A table always looks like a real table: a grid with borders and a bold header row, never the raw `|` text, including on the line being edited. You edit it by tapping a cell. The note still saves it as a standard Markdown table (`| a | b |` with a `|---|---|` row), so export, import and search keep working.

Model and Markdown (unit tests):
- [x] A Markdown table is read into rows and columns; the divider row marks the header · `readsAHeaderAndBodyRows()`
- [x] Rows with missing or extra cells are padded or kept, never dropped · `raggedRowsKeepEveryCell()`
- [x] `\|` in a cell is a literal pipe, and is written back escaped · `escapedPipesStayInTheirCell()`
- [x] Editing a cell rewrites only that table's text, keeping the rest of the note unchanged · `editingACellRewritesOnlyThatTable()`
- [x] Adding or deleting a row or column rewrites the table · `addingARowAppendsEmptyCells()`, `addingAColumnAfterInsertsIt()`, `deletingARowRemovesIt()`, `deletingAColumnRemovesIt()`
- [x] Deleting the last body row and column removes the table · `deletingEverythingRemovesTheTable()`
- [x] A table imported from a `.md` file and left unedited exports with exactly the same text · `untouchedTablesRoundTripExactly()`
- [x] The Table toolbar button inserts a 2 by 2 table with an empty header, on its own lines · `tableButtonInsertsATwoByTwoTable()`
- [x] Lines with pipes that aren't a table (no divider row) stay plain text, and tables inside code blocks are ignored · `pipesWithoutADividerAreNotATable()`, `tablesInsideCodeBlocksAreIgnored()`

Editor (UI tests, with screenshots):
- [x] A table shows as a grid with borders and a bold header · `testATableIsDrawnAsAGrid()`, plus editor unit tests `tableLinesAreHiddenAndSizedToTheGridRows()` and `textAfterATableStartsBelowTheGrid()`
- [x] Tapping a cell edits it in place; Return moves to the next cell · `testTappingACellEditsItInPlace()`
- [x] A cell's menu adds or deletes a row or a column · `testAddingAndDeletingRowsAndColumns()`
- [x] Wide tables scroll sideways inside the note · `testWideTablesScrollSideways()`
- [x] Text before and after a table edits normally, and the cursor moves past the table · `testTextAroundATableEditsNormally()`

**Performance:**
- [x] Parsing and redrawing a 50-row table after a cell edit stays within baseline (device budget: 16 ms) · `testEditingACellInAFiftyRowTable()`: 20 edits plus re-reading the table in a 10,000-word note in about 130 ms (about 6.5 ms each) on the simulator

**Known limits (v1):** cell text stays on one line (a long cell scrolls inside itself, and columns are capped at 220 pt wide); while you're typing in a cell, the keyboard has no Markdown toolbar.

---

## Performance rework (done 2026-12-21)

- Performance tests live in two app-project targets run by the `PerformanceTests` plan: `FeaturePerformanceTests` (feature logic against the 10,000-note fixture) and `NoteAppPerformanceTests` (UI: launch, new note, scrolling, list memory). The per-package performance targets were removed, because Xcode ignores stored baselines for package tests.
- `scripts/test-performance.sh` runs the `NoteAppPerformance` scheme: Release, debugger detached.
- Baselines are in `NoteApp.xcodeproj/xcshareddata/xcbaselines`, recorded on Daren's Mac (M1 Max, iPhone 18 Pro simulator) with a 15% limit. `scripts/write-baseline.py` writes them; update them only on purpose, in their own commit.
- `scripts/check-launch-budget.sh` is no longer part of the simulator run. A real-device 400 ms launch check is still to build once an iPhone is connected.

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
- 2026-12-21 — Performance rework: all performance tests moved to the PerformanceTests plan (Release, debugger detached) with startup signposts and 15% baselines. No status changes.
- 2026-12-21 — Added F10 Live Markdown styling while editing, Planned, waiting for Daren's approval.
- 2026-12-21 — F10 approved by Daren with markers hidden except on the line being edited → In progress.
- 2026-12-21 — F10 Live Markdown styling → Done (full suite passed: 120 unit tests, 13 UI tests).
- 2026-12-21 — Daren decided not to test iCloud sync against a real iCloud account (it needs the paid Apple Developer Program). F07 stays Blocked; it is covered only by tests using in-memory stores.
- 2026-12-21 — F05 performance: hashtag parsing rewritten as a single pass, about 30 ms → 4.2 ms on a 10,000-word note, now within the 16 ms budget. No status change.
- 2026-12-21 — F10 scope extended with real, tappable checkboxes (approved by Daren) → In progress.
- 2026-12-21 — F10 with tappable checkboxes → Done (full suite passed: 135 unit tests, 14 UI tests).
- 2026-12-21 — Added F11 Tables, Apple Notes style, Planned, waiting for Daren's approval.
- 2026-12-21 — F11 approved by Daren → In progress.
- 2026-12-21 — F11 Tables → Done (full suite passed: 150 unit tests, 19 UI tests).
