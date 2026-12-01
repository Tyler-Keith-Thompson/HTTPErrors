// Property tests of ContentRange: any valid value serializes as a naive reference spells it with
// string interpolation and parses back to itself, the same value spelled with leading zeros and
// surrounding whitespace parses to it too, and a range RFC 9110 §14.4 makes invalid throws.
// Numbers are drawn small (where off-by-one bugs live) or from the generator's full 64 bits.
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

@Suite("ContentRange: properties", .timeLimit(.minutes(1)))
struct ContentRangePropertyTests {
    /// Characters a token may hold, letters in both cases.
    static let tokenCharacters: [Character] = Array("!#$%&'*+-.^_`|~0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")

    @Test("Any valid value serializes as the reference spells it, and parses back from that and from a spelling with leading zeros and whitespace", .tags(.randomized))
    func roundTrip() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 1_000, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let unit = String((0 ..< generator.integer(in: 1 ... 6)).map { _ in Self.tokenCharacters[generator.integer(in: 0 ..< Self.tokenCharacters.count)] })
            let first = Self.number(&generator)
            let last = Self.number(&generator)
            let (low, high) = (min(first, last), max(first, last))
            // A complete length past the last position: unknown, or the last plus 1 through 1000,
            // where that fits.
            let completeLength: UInt64? = generator.bernoulli(0.3) || high > .max - 1_000 ? nil : high + UInt64(generator.integer(in: 1 ... 1_000))
            let isSatisfied = generator.bernoulli(0.7)
            let unsatisfiedLength = Self.number(&generator)
            let range: ContentRange.Range = isSatisfied ? .satisfied(low ... high, completeLength: completeLength) : .unsatisfied(completeLength: unsatisfiedLength)
            let expectedFieldValue = isSatisfied
                ? "\(unit) \(low)-\(high)/\(completeLength.map { "\($0)" } ?? "*")"
                : "\(unit) */\(unsatisfiedLength)"
            let zeros = (0 ..< 3).map { _ in String(repeating: "0", count: generator.integer(in: 0 ... 3)) }
            let whitespace = (0 ..< 2).map { _ in ["", " ", "\t", " \t "][generator.integer(in: 0 ... 3)] }
            let spelling = isSatisfied
                ? "\(whitespace[0])\(unit) \(zeros[0])\(low)-\(zeros[1])\(high)/\(completeLength.map { "\(zeros[2])\($0)" } ?? "*")\(whitespace[1])"
                : "\(whitespace[0])\(unit) */\(zeros[0])\(unsatisfiedLength)\(whitespace[1])"
            let expected = try ContentRange(unit: unit, range: range)

            let actual = try ContentRange(expected.fieldValue)
            let actualFromSpelling = try ContentRange(spelling)

            #expect(expected.fieldValue == expectedFieldValue, "seed \(seed)")
            #expect(actual == expected, "seed \(seed)")
            #expect(actualFromSpelling == expected, "seed \(seed), \(spelling.debugDescription)")
        }
    }

    @Test("A last position below the first, or a complete length no greater than the last, throws", .tags(.randomized))
    func invalidRangeThrows() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 1_000, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let first = Self.number(&generator)
            let last = Self.number(&generator)
            let length = Self.number(&generator)
            let (low, high) = (min(first, last), max(first, last))
            // Either the positions reversed, or in order with a length that doesn't pass the last.
            let fieldValue = low < high && generator.bernoulli(0.5)
                ? "bytes \(high)-\(low)/*"
                : "bytes \(low)-\(high)/\(min(length, high))"

            #expect(throws: MalformedContentRange(), "seed \(seed), \(fieldValue)") { try ContentRange(fieldValue) }
        }
    }

    /// A number drawn small, 0 through 1000, or from all 64 bits, half the time each.
    static func number(_ generator: inout Xoshiro256StarStar) -> UInt64 {
        generator.bernoulli(0.5) ? UInt64(generator.integer(in: 0 ... 1_000)) : generator.next()
    }
}
