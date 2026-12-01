// Property tests of Upgrade: any list of protocols serializes and parses back to itself, and any
// text over a small alphabet of token characters, separators and delimiters parses exactly as a
// naive reference reads it (split on commas, trim spaces and tabs, drop empty elements, each
// element a token or two joined by one `/`), or throws exactly when the reference rejects it.
// propertyCheck draws only each case's seed, with the generator's raw next(); the case's values
// come from a SwiftPRNG generator with that seed through its platform-stable draws, so a failure's
// reported input is a seed that reproduces it on every platform and Swift release, with `seeds`
// set to `Gen<UInt64>.always(<seed>)`.

import Generators
import HTTPErrorsTestSupport
import HTTPFieldValues
import PropertyBased
import Sampling
import Testing

@Suite("Upgrade: properties", .timeLimit(.minutes(1)))
struct UpgradePropertyTests {
    /// Characters a token may hold, letters in both cases.
    static let tokenCharacters: [Character] = Array("!#$%&'*+-.^_`|~0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
    /// Token characters, separators repeated so lists and versions come up often, and delimiters
    /// no token holds.
    static let alphabet: [Character] = Array("Hh2.x,,,//  \t;\"@")

    @Test("Any list of protocols serializes and parses back to the same protocols", .tags(.randomized))
    func roundTrip() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            func token() -> String {
                String((0 ..< generator.integer(in: 1 ... 6)).map { _ in Self.tokenCharacters[generator.integer(in: 0 ..< Self.tokenCharacters.count)] })
            }
            let expected = Upgrade(try (0 ..< generator.integer(in: 0 ... 5)).map { _ in
                try Upgrade.Product(name: token(), version: generator.bernoulli(0.5) ? token() : nil)
            })

            let actual = try Upgrade(expected.fieldValue)

            #expect(actual == expected, "seed \(seed)")
            #expect(actual.fieldValue == expected.fieldValue, "seed \(seed)")
        }
    }

    @Test("Any text parses as the reference reads it, and throws exactly when the reference rejects it", .tags(.randomized))
    func matchesReference() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 1_000, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let fieldValue = String((0 ..< generator.integer(in: 0 ... 16)).map { _ in Self.alphabet[generator.integer(in: 0 ..< Self.alphabet.count)] })
            let expected = Self.reference(fieldValue)

            let actual = (try? Upgrade(fieldValue))?.products.map { (product: Upgrade.Product) in product.version.map { "\(product.name)/\($0)" } ?? product.name }

            #expect(actual == expected, "seed \(seed), \(fieldValue.debugDescription)")
        }
    }

    /// The protocols in `fieldValue` as written, read the naive way, or `nil` when an element is
    /// not a token or two tokens joined by one `/`.
    static func reference(_ fieldValue: String) -> [String]? {
        func isWhitespace(_ character: Character) -> Bool { character == " " || character == "\t" }
        func isToken(_ text: Substring) -> Bool { !text.isEmpty && text.allSatisfy(tokenCharacters.contains) }
        var products: [String] = []
        for element in fieldValue.split(separator: ",", omittingEmptySubsequences: false) {
            let product = String(String(element.drop(while: isWhitespace).reversed()).drop(while: isWhitespace).reversed())
            if product.isEmpty { continue }
            let parts = product.split(separator: "/", omittingEmptySubsequences: false)
            guard (1 ... 2).contains(parts.count), parts.allSatisfy(isToken) else { return nil }
            products.append(product)
        }
        return products
    }
}
