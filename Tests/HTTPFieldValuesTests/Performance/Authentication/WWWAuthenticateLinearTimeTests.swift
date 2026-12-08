import HTTPTypes
import HTTPFieldValues
import Testing

// The tests run one at a time: run side by side, the timed parses slow one another several times
// over, enough to fail a bound on a busy machine.
@Suite("WWW-Authenticate parses hostile input in linear time", .serialized, .timeLimit(.minutes(1)))
struct WWWAuthenticateLinearTimeTests {
    // The token68 is letters, then padding, then an `x` no token68 may hold after padding: the
    // token68 alternative reads the whole run before giving way, and the auth-param alternative
    // reads it again as a name followed by `=`, so this is the input where both read the most.
    @Test("A Basic challenge of 1 MB of token68 characters and then x fails in linear time: twice the characters take less than three times as long")
    func token68ThenStrayByte() throws {
        let length: Int = 1 << 20
        let scheme: String = "Basic "
        let letter: String = "a"
        let padding: String = "="
        let strayByte: String = "x"
        let runs: Int = 9
        let maximumRatio: Double = 3
        let value: String = scheme + String(repeating: letter, count: length / 2) + String(repeating: padding, count: length / 2) + strayByte
        let doubledValue: String = scheme + String(repeating: letter, count: length) + String(repeating: padding, count: length) + strayByte
        let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: value)])
        let doubledFields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: doubledValue)])
        // Elapsed time is what this test measures, not something it waits on, so it reads
        // ContinuousClock directly rather than a clock registered on Container.
        let clock = ContinuousClock()
        func parse(_ fields: HTTPFields) {
            _ = try? fields.value(WWWAuthenticate.self)
        }
        parse(fields)
        parse(doubledFields)

        // Each round times both sizes back to back, so a burst of load from elsewhere slows both
        // sizes' runs alike rather than one size's, and the fastest of each still escapes it.
        let rounds = (0 ..< runs).map { _ in (clock.measure { parse(fields) }, clock.measure { parse(doubledFields) }) }
        let durations = rounds.map(\.0)
        let doubledDurations = rounds.map(\.1)

        let fastest = try #require(durations.min())
        let doubledFastest = try #require(doubledDurations.min())
        let actual: Double = doubledFastest / fastest
        #expect(actual < maximumRatio, "Ratio \(actual): 1 MB took \(fastest), 2 MB took \(doubledFastest)")
    }

    // Half the auth-params have a token value and half a quoted-string, and every one is a list
    // element that might have started a challenge: the cases an element tried as an auth-param,
    // then as a challenge, or a quoted-string tried before a token, would pay a thrown failure for.
    // Timed only in an optimized build: a debug build doesn't specialize swift-parsing's generics,
    // so it is slow however the parser is written, while what this bound catches, a parser that
    // throws per list element, shows only in release (`just test-release`).
    @Test("WWW-Authenticate of one challenge with 20,000 auth-params parses in under 100 ms", .disabled(if: _isDebugAssertConfiguration(), "Timed only in an optimized build"))
    func manyParametersDuration() throws {
        let expectedCount: Int = 20_000
        // The fastest of several runs keeps a busy machine from failing it.
        let runs: Int = 5
        // About 17 ms in release on an M-series Mac. A thrown failure per token value and per
        // quoted-string took 77 ms there, and several times that on Linux, where the bound
        // catches it.
        let maximumDuration: Duration = .milliseconds(100)
        func parameter(_ index: Int) -> String {
            index.isMultiple(of: 2) ? "a\(index)=b" : "a\(index)=\"b\""
        }
        let value: String = "Digest " + (0 ..< expectedCount).map(parameter).joined(separator: ", ")
        // Elapsed time is what this test measures, not something it waits on, so it reads
        // ContinuousClock directly rather than a clock registered on Container.
        let clock = ContinuousClock()
        func parse(_ value: String) {
            _ = try? WWWAuthenticate(value)
        }
        let challenges = try WWWAuthenticate(value).challenges
        let actualCount = try #require(challenges.first).parameters.count

        let durations = (0 ..< runs).map { _ in clock.measure { parse(value) } }

        let actual = try #require(durations.min())
        #expect(challenges.count == 1)
        #expect(actualCount == expectedCount)
        #expect(actual < maximumDuration, "20,000 auth-params took \(actual)")
    }

    // Each round holds a challenge whose first element is an auth-param, one with a token68, one
    // with nothing after its scheme, and one more auth-param: every way a challenge starts, each
    // of which a parser trying alternatives in turn reaches through a thrown failure. Timed only
    // in an optimized build, as above.
    @Test("WWW-Authenticate of 20,000 challenges parses in under 100 ms", .disabled(if: _isDebugAssertConfiguration(), "Timed only in an optimized build"))
    func manyChallengesDuration() throws {
        let rounds: Int = 5_000
        let element: String = "Basic realm=\"a\", charset=UTF-8, Negotiate YIIBhQ==, Bearer, Digest nonce=b, "
        let expectedCount: Int = 4 * rounds
        // The fastest of several runs keeps a busy machine from failing it.
        let runs: Int = 5
        // About 28 ms in release on an M-series Mac; thrown failures on the way to each
        // challenge's start took 196 ms there.
        let maximumDuration: Duration = .milliseconds(100)
        let value: String = String(repeating: element, count: rounds)
        // Elapsed time is what this test measures, not something it waits on, so it reads
        // ContinuousClock directly rather than a clock registered on Container.
        let clock = ContinuousClock()
        func parse(_ value: String) {
            _ = try? WWWAuthenticate(value)
        }
        let actualCount = try WWWAuthenticate(value).challenges.count

        let durations = (0 ..< runs).map { _ in clock.measure { parse(value) } }

        let actual = try #require(durations.min())
        #expect(actualCount == expectedCount)
        #expect(actual < maximumDuration, "20,000 challenges took \(actual)")
    }
}
