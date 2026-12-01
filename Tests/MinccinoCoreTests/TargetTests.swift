import Testing
@testable import MinccinoCore

@Suite struct TargetTests {
    @Test func differentProcessNeverMatches() {
        let a = Target(processID: 1, focusedElement: FocusToken("field"))
        let b = Target(processID: 2, focusedElement: FocusToken("field"))
        #expect(!a.matches(b))
    }

    @Test func sameProcessSameElementMatches() {
        let a = Target(processID: 1, focusedElement: FocusToken("field"))
        let b = Target(processID: 1, focusedElement: FocusToken("field"))
        #expect(a.matches(b))
    }

    @Test func sameProcessDifferentElementDoesNotMatch() {
        let a = Target(processID: 1, focusedElement: FocusToken("field"))
        let b = Target(processID: 1, focusedElement: FocusToken("other"))
        #expect(!a.matches(b))
    }

    @Test func missingElementOnEitherSideFallsBackToProcess() {
        let known = Target(processID: 1, focusedElement: FocusToken("field"))
        let unknown = Target(processID: 1)
        #expect(known.matches(unknown))
        #expect(unknown.matches(known))
        #expect(unknown.matches(unknown))
    }

    @Test func acceptsTextIsIgnoredWhenMatching() {
        let a = Target(processID: 1, focusedElement: FocusToken(7), acceptsText: true)
        let b = Target(processID: 1, focusedElement: FocusToken(7), acceptsText: false)
        #expect(a.matches(b))
    }

    @Test func tokensOfDifferentTypesDiffer() {
        #expect(FocusToken(1) != FocusToken("1"))
    }
}
