import Foundation
import Testing
@testable import MinccinoCore

struct MessagesTests {
    static let shown: [PolishOutcome] = [
        .leftOnClipboard(.targetChanged),
        .leftOnClipboard(.targetReadOnly),
        .failed(.permissionMissing),
        .failed(.noSelection),
        .failed(.selectionTooLong(count: 25_000)),
        .failed(.agentMissing),
        .failed(.agentFailed(message: "boom")),
        .failed(.agentEmpty),
        .failed(.agentTimedOut),
    ]

    @Test(arguments: [PolishOutcome.replaced, .ignored])
    func silentOutcomesHaveNoMessage(_ outcome: PolishOutcome) {
        #expect(Messages.text(for: outcome) == nil)
    }

    @Test(arguments: shown)
    func otherOutcomesHaveText(_ outcome: PolishOutcome) {
        #expect(Messages.text(for: outcome)?.isEmpty == false)
    }

    @Test func messagesAreDistinct() {  // SC-009
        let texts = Self.shown.compactMap { Messages.text(for: $0) }
        #expect(Set(texts).count == Self.shown.count)
    }

    @Test func tooLongShowsCountAndLimit() throws {
        let text = try #require(Messages.text(for: .failed(.selectionTooLong(count: 25_000))))
        #expect(text.contains(25_000.formatted()))
        #expect(text.contains(Limits.maxSelectionLength.formatted()))
    }

    @Test func agentFailedIncludesMessage() throws {
        let text = try #require(Messages.text(for: .failed(.agentFailed(message: "rate limited"))))
        #expect(text.hasSuffix("rate limited"))
    }
}
