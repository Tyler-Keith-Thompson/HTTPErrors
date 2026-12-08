// Property tests of HTTPServerError's initializers against a naive reference, over codes from
// 0 through 999. propertyCheck draws only each case's seed, with the generator's
// raw next(); the case's values come from a SwiftPRNG generator with that seed through its
// platform-stable draws, so a failure's reported input is a seed that reproduces it on every
// platform and Swift release, with `seeds` set to `Gen<UInt64>.always(<seed>)`.

import Foundation
import Generators
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import PropertyBased
import Sampling
import Testing

@Suite("HTTPServerError: initializer properties", .timeLimit(.minutes(1)))
struct HTTPServerErrorPropertyTests {
    @Test("The initializer succeeds exactly for codes 500 through 599", .tags(.randomized))
    func initializerMatchesServerClass() async throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let code = generator.integer(in: 100 ... 999)
            let response = HTTPResponse(status: HTTPResponse.Status(code: code))
            let expected = (500 ... 599).contains(code)

            let actual = (try? HTTPServerError(request: request, response: response, data: Data(), url: url)) != nil

            #expect(actual == expected, "seed \(seed), code \(code)")
        }
    }

    @Test("The invalid-status initializer succeeds exactly for codes outside 100 through 599, as a 500", .tags(.randomized))
    func invalidStatusInitializerMatchesInvalidCodes() async throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let code = generator.integer(in: 0 ... 999)
            let response = HTTPResponse(status: HTTPResponse.Status(code: code))
            let expected: Int? = code < 100 || code > 599 ? 500 : nil

            let actual = (try? HTTPServerError(request: request, invalidStatusResponse: response, data: Data(), url: url))?.status.code

            #expect(actual == expected, "seed \(seed), code \(code)")
        }
    }
}
