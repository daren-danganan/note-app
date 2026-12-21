import Foundation
import Testing
import NoteCore
import MarkdownToolbar

@Suite struct CheckboxToggleTests {
    private let text = "# List\n- [ ] milk\n- [x] eggs\nplain"

    private func location(of piece: String) -> Int {
        (text as NSString).range(of: piece).location
    }

    @Test func togglingAnUncheckedBoxChecksIt() {
        let state = TextEditState(text: text, selection: NSRange(location: 0, length: 0))
        let result = CheckboxToggle.toggle(in: state, atCharacter: location(of: "- [ ] milk") + 1)

        #expect(result?.text == "# List\n- [x] milk\n- [x] eggs\nplain")
    }

    @Test func togglingACheckedBoxUnchecksIt() {
        let state = TextEditState(text: text, selection: NSRange(location: 0, length: 0))
        let result = CheckboxToggle.toggle(in: state, atCharacter: location(of: "- [x] eggs") + 3)

        #expect(result?.text == "# List\n- [ ] milk\n- [ ] eggs\nplain")
    }

    @Test func togglingKeepsTheSelection() {
        let selection = NSRange(location: location(of: "plain"), length: 2)
        let state = TextEditState(text: text, selection: selection)
        let result = CheckboxToggle.toggle(in: state, atCharacter: location(of: "- [ ] milk"))

        #expect(result?.selection == selection)
    }

    @Test func togglingOutsideACheckboxDoesNothing() {
        let state = TextEditState(text: text, selection: NSRange(location: 0, length: 0))

        #expect(CheckboxToggle.toggle(in: state, atCharacter: location(of: "milk")) == nil)
        #expect(CheckboxToggle.toggle(in: state, atCharacter: location(of: "plain")) == nil)
        #expect(CheckboxToggle.toggle(in: state, atCharacter: 999) == nil)
    }
}
