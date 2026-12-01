// Property tests of Allow: any list of methods serializes and parses back to itself, and any text
// over a small alphabet of token characters, separators and delimiters parses exactly as a naive
// reference reads it (split on commas, trim spaces and tabs, drop empty elements, every element a
// token), or throws exactly when the reference rejects it.
// propertyCheck draws only each case's seed, with the generator's raw next(); the case's values
// come from a SwiftPRNG generator with that seed through its platform-stable draws, so a failure's
// reported input is a seed that reproduces it on every platform and Swift release, with `seeds`
// set to `Gen<UInt64>.always(<seed>)`.

import Generators
import HTTPErrorsTestSupport
import HTTPFieldValues
import HTTPTypes
import PropertyBased
import Sampling
import Testing

@Suite("Allow: properties", .timeLimit(.minutes(1)))
struct AllowPropertyTests {
    /// Characters a token may hold, letters in both cases.
    static let tokenCharacters: [Character] = Array("!#$%&'*+-.^_`|~0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
    /// Token characters, separators repeated so lists come up often, and delimiters no token holds.
    static let alphabet: [Character] = Array("GETa1-!,,,  \t\t;/\"@")

    @Test("Any list of methods serializes and parses back to the same methods", .tags(.randomized))
    func roundTrip() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let names = (0 ..< generator.integer(in: 0 ... 6)).map { _ in
                String((0 ..< generator.integer(in: 1 ... 8)).map { _ in Self.tokenCharacters[generator.integer(in: 0 ..< Self.tokenCharacters.count)] })
            }
            // Every name is a token, which HTTPTypes accepts as a method.
            let expected = Allow(names.compactMap { HTTPRequest.Method($0) })

            let actual = try Allow(expected.fieldValue)

            #expect(actual == expected, "seed \(seed)")
        }
    }

    @Test("Any text parses as the reference reads it, and throws exactly when the reference rejects it", .tags(.randomized))
    func matchesReference() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 1_000, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let fieldValue = String((0 ..< generator.integer(in: 0 ... 16)).map { _ in Self.alphabet[generator.integer(in: 0 ..< Self.alphabet.count)] })
            let expected = Self.reference(fieldValue)

            let actual = (try? Allow(fieldValue))?.methods.map(\.rawValue)

            #expect(actual == expected, "seed \(seed), \(fieldValue.debugDescription)")
        }
    }

    /// The method names in `fieldValue`, read the naive way, or `nil` when an element is no token.
    static func reference(_ fieldValue: String) -> [String]? {
        func isWhitespace(_ character: Character) -> Bool { character == " " || character == "\t" }
        var names: [String] = []
        for element in fieldValue.split(separator: ",", omittingEmptySubsequences: false) {
            let name = String(String(element.drop(while: isWhitespace).reversed()).drop(while: isWhitespace).reversed())
            if name.isEmpty { continue }
            guard name.allSatisfy(tokenCharacters.contains) else { return nil }
            names.append(name)
        }
        return names
    }
}
