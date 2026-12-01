import HTTPErrorModule
import HTTPErrorsTestSupport
import Testing

@Suite("NotClientErrorStatus")
struct NotClientErrorStatusTests {
    @Test("Every NotClientErrorStatus is equal and hashes equally", .tags(.conformance))
    func equalAndHashable() {
        let expected = NotClientErrorStatus()

        let actual = NotClientErrorStatus()

        #expect(actual == expected)
        #expect(actual.hashValue == expected.hashValue)
        #expect(Set([actual, expected]).count == 1)
    }

    @Test("A thrown NotClientErrorStatus is caught as itself")
    func caughtAsItself() {
        func make() throws(NotClientErrorStatus) {
            throw NotClientErrorStatus()
        }

        #expect(throws: NotClientErrorStatus()) {
            try make()
        }
    }
}
