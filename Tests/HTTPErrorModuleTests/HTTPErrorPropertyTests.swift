// Property tests of HTTPError's description against a naive reference, over every client and
// server error status code, standard and extension methods, with and without a request.
// propertyCheck draws only each case's seed, with the generator's raw next(); the case's values
// come from a SwiftPRNG generator with that seed through its platform-stable draws, so a failure's
// reported input is a seed that reproduces it on every platform and Swift release, with `seeds`
// set to `Gen<UInt64>.always(<seed>)`.

import Foundation
import Generators
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import PropertyBased
import Sampling
import Testing

@Suite("HTTPError: description properties", .timeLimit(.minutes(1)))
struct HTTPErrorPropertyTests {
    @Test("The description is the type's name, then in parentheses the code and, with a request, a comma, a space and the method", .tags(.randomized))
    func descriptionMatchesReference() async {
        struct Answered: HTTPError {
            let status: HTTPResponse.Status
            let request: HTTPRequest?
            let response: HTTPResponse?
            let data: Data?
            let url: URL?
        }
        let methods: [String] = ["GET", "HEAD", "POST", "PUT", "DELETE", "CONNECT", "OPTIONS", "TRACE", "PATCH", "PURGE", "PROPFIND", "X-CUSTOM"]
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let code = generator.integer(in: 400 ... 599)
            let hasRequest = generator.bernoulli(0.5)
            let drawnMethod = generator.element(in: methods)
            let methodName = try #require(drawnMethod)
            let method = try #require(HTTPRequest.Method(methodName))
            let request = hasRequest ? HTTPRequest(method: method, scheme: "https", authority: "example.com", path: "/items/\(seed)") : nil
            let status = HTTPResponse.Status(code: code)
            let sut = Answered(status: status, request: request, response: HTTPResponse(status: status), data: Data("\(seed)".utf8), url: nil)
            let expected = hasRequest ? "Answered(" + String(code) + ", " + methodName + ")" : "Answered(" + String(code) + ")"

            let actual = sut.description

            #expect(actual == expected, "seed \(seed)")
        }
    }
}
