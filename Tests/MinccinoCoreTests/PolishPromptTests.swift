import Testing
@testable import MinccinoCore

struct PolishPromptTests {
    @Test(arguments: ["", " ", "\t", "\n", " \t\r\n "])
    func rejectsEmptyOrWhitespace(_ text: String) {
        #expect(PolishPrompt(text) == nil)
    }

    @Test func storesValidTextUnchanged() {
        let text = "  Make it formal.\n"
        #expect(PolishPrompt(text)?.text == text)
    }

    @Test func defaultIsValidAndDefault() {
        #expect(PolishPrompt(PolishPrompt.default.text) != nil)
        #expect(PolishPrompt.default.isDefault)
    }

    @Test func customIsNotDefault() {
        #expect(PolishPrompt("Make it formal.")?.isDefault == false)
    }
}
