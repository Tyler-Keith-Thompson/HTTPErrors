// Property test of obs-text in an authentication field: any realm of quotable bytes holding at
// least one that isn't UTF-8 reads as the naive ISO-8859-1 reading of its unescaped bytes, and
// setValue sends the field back as the bytes it came from (RFC 9110 §5.5, §5.6.4).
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

@Suite("Authentication fields: obs-text properties")
struct AuthenticationObsTextPropertyTests {
    @Test("A realm of random quotable bytes, one at least not UTF-8, reads as each unescaped byte's ISO-8859-1 character and is sent back as the same bytes", .tags(.randomized))
    func realmRoundTrip() async {
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            // The realm's bytes before quoting: a tab, a space, visible ASCII and obs-text, the
            // bytes a quoted-string carries, with a 0xFF, which UTF-8 never holds, somewhere.
            var realm: [UInt8] = (0 ..< generator.integer(in: 0 ... 12)).map { _ in
                switch generator.integer(in: 0 ... 3) {
                case 0: UInt8(generator.integer(in: 0x80 ... 0xFF))
                case 1: [0x09, 0x20][generator.integer(in: 0 ... 1)]
                default: UInt8(generator.integer(in: 0x21 ... 0x7E))
                }
            }
            realm.insert(0xFF, at: generator.integer(in: 0 ... realm.count))
            // The quoted-string a sender generates: only `"` and `\` escaped (RFC 9110 §5.6.4).
            var line: [UInt8] = Array("Basic realm=\"".utf8)
            for byte in realm {
                if byte == 0x22 || byte == 0x5C { line.append(0x5C) }
                line.append(byte)
            }
            line.append(0x22)
            let expectedRealm = String(String.UnicodeScalarView(realm.map { Unicode.Scalar($0) }))
            let expectedBytes: [[UInt8]] = [line]
            let fields = HTTPFields([HTTPField(name: .wwwAuthenticate, value: line)])

            let actual = try #require(try fields.value(WWWAuthenticate.self))
            var sent = HTTPFields()
            sent.setValue(actual)
            let reread = try #require(try sent.value(WWWAuthenticate.self))

            #expect(actual.challenges.first?.realm == expectedRealm)
            #expect(sent[fields: .wwwAuthenticate].map { $0.withUnsafeBytesOfValue { Array($0) } } == expectedBytes)
            #expect(reread == actual)
        }
    }
}
