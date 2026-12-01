import HTTPErrorModule
import HTTPErrorsTestSupport
import Testing

@Suite("NotServerErrorStatus")
struct NotServerErrorStatusTests {
    @Test("Every NotServerErrorStatus is equal and hashes equally", .tags(.conformance))
    func equalAndHashable() {
        let expected = NotServerErrorStatus()

        let actual = NotServerErrorStatus()

        #expect(actual == expected)
        #expect(actual.hashValue == expected.hashValue)
        #expect(Set([actual, expected]).count == 1)
    }

    @Test("A thrown NotServerErrorStatus is caught as itself")
    func caughtAsItself() {
        func make() throws(NotServerErrorStatus) {
            throw NotServerErrorStatus()
        }

        #expect(throws: NotServerErrorStatus()) {
            try make()
        }
    }
}
