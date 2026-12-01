// Property tests of both initializers together: a code builds its own class's error and makes the
// other class's initializer throw that class's error, and a code outside 400 through 599 builds
// neither. propertyCheck draws only each case's seed, with the generator's raw next(); the case's
// values come from a SwiftPRNG generator with that seed through its platform-stable draws, so a
// failure's reported input is a seed that reproduces it on every platform and Swift release,
// with `seeds` set to `Gen<UInt64>.always(<seed>)`.

import Foundation
import Generators
import HTTPErrorModule
import HTTPErrorsTestSupport
import HTTPTypes
import PropertyBased
import Sampling
import Testing

@Suite("Both error classes: which initializer accepts a code", .timeLimit(.minutes(1)))
struct HTTPErrorStatusPropertyTests {
    @Test("Every 4xx code builds an HTTPClientError, and HTTPServerError throws NotServerErrorStatus for it", .tags(.randomized))
    func clientCodesBuildOnlyClientErrors() async throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let code = generator.integer(in: 400 ... 499)
            let response = HTTPResponse(status: HTTPResponse.Status(code: code))
            let expectedCode = code
            func buildOther() throws(NotServerErrorStatus) {
                _ = try HTTPServerError(request: request, response: response, data: Data(), url: url)
            }

            let actual = try? HTTPClientError(request: request, response: response, data: Data(), url: url)

            #expect(actual?.status.code == expectedCode, "seed \(seed), code \(code)")
            #expect(throws: NotServerErrorStatus.self, "seed \(seed), code \(code)", performing: buildOther)
        }
    }

    @Test("Every 5xx code builds an HTTPServerError, and HTTPClientError throws NotClientErrorStatus for it", .tags(.randomized))
    func serverCodesBuildOnlyServerErrors() async throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let code = generator.integer(in: 500 ... 599)
            let response = HTTPResponse(status: HTTPResponse.Status(code: code))
            let expectedCode = code
            func buildOther() throws(NotClientErrorStatus) {
                _ = try HTTPClientError(request: request, response: response, data: Data(), url: url)
            }

            let actual = try? HTTPServerError(request: request, response: response, data: Data(), url: url)

            #expect(actual?.status.code == expectedCode, "seed \(seed), code \(code)")
            #expect(throws: NotClientErrorStatus.self, "seed \(seed), code \(code)", performing: buildOther)
        }
    }

    @Test("A code below 400 or above 599 builds neither error", .tags(.randomized))
    func otherCodesBuildNeither() async throws {
        let url = try #require(URL(string: "https://example.com/users"))
        let request = HTTPRequest(method: .get, url: url)
        let seeds = Generator<UInt64, Shrink.None<UInt64>>(run: { $0.next() }, shrink: { _ in Shrink.None() })
        let expected: [Bool] = [false, false]

        await propertyCheck(count: 500, input: seeds) { seed in
            var generator = Xoshiro256StarStar(seed: seed)
            let code = generator.bernoulli(0.5) ? generator.integer(in: 100 ... 399) : generator.integer(in: 600 ... 999)
            let response = HTTPResponse(status: HTTPResponse.Status(code: code))

            let actual = [
                (try? HTTPClientError(request: request, response: response, data: Data(), url: url)) != nil,
                (try? HTTPServerError(request: request, response: response, data: Data(), url: url)) != nil,
            ]

            #expect(actual == expected, "seed \(seed), code \(code)")
        }
    }
}
