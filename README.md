# HTTPErrors

Typed HTTP error statuses for Swift. A server's 4xx answer is an `HTTPClientError` and its 5xx
answer is an `HTTPServerError`, and both conform to the `HTTPError` protocol, so one
`catch let error as any HTTPError` handles either, and named constants such as `.notFound` let you
match a specific status. Each error carries the status, the request, the response, the body and
the final URL, and its description leaves out user data. HTTPErrors is built on Apple's
[swift-http-types](https://github.com/apple/swift-http-types) with no HTTP client attached, so any
client or server can throw and match the same errors.
[RESTService](https://github.com/Tyler-Keith-Thompson/RESTService) re-exports it.

[Documentation](https://tyler-keith-thompson.github.io/HTTPErrors/documentation/)

## Installation

HTTPErrors requires Swift 6.4 and supports macOS 15, iOS 18, tvOS 18, watchOS 11 and visionOS 2
or later, and Linux.

```swift
dependencies: [
    .package(url: "https://github.com/Tyler-Keith-Thompson/HTTPErrors", from: "0.0.1"),
],
```

Then add a product to your target, either the umbrella or individual modules:

```swift
.target(name: "MyApp", dependencies: [
    .product(name: "HTTPErrors", package: "HTTPErrors"),
    // or, for example:
    // .product(name: "HTTPErrorModule", package: "HTTPErrors"),
]),
```

## Usage

Every example here is a test in `Tests/HTTPErrorsTests`, so it cannot drift from the code.

An HTTP client throws an `HTTPClientError` for a 4xx answer. A caller matches one status with
its named constant and handles every other error status as `any HTTPError`:

```swift
import Foundation
import HTTPErrors

func fetchUser(at url: URL, answeredWith status: HTTPResponse.Status) throws -> Data {
    // What a client throws when the server answers with a 4xx.
    throw try HTTPClientError(
        request: HTTPRequest(method: .get, url: url),
        response: HTTPResponse(status: status),
        data: Data(),
        url: url
    )
}

func user(at url: URL, answeredWith status: HTTPResponse.Status) throws -> Data? {
    do {
        return try fetchUser(at: url, answeredWith: status)
    } catch HTTPClientError.notFound {
        return nil
    } catch let error as any HTTPError {
        print(error)  // HTTPClientError(403, GET) for a 403
        throw error
    }
}
```

## Modules

| Module | Holds |
|---|---|
| `HTTPErrorModule` | The `HTTPError` protocol, `HTTPClientError` for 4xx statuses and `HTTPServerError` for 5xx statuses, each with the `Details` its status's response carries, and the errors `NotClientErrorStatus` and `NotServerErrorStatus` |
| `HTTPFieldValues` | The `HTTPFieldValue` protocol for reading and writing a header field as a type, and the fields error responses carry: `RetryAfter`, `WWWAuthenticate`, `ProxyAuthenticate`, `Allow`, `ContentRange` and `Upgrade` |

## Development

Bazel is the development build; SwiftPM is the published package. Both are generated from
`scripts/modules.py`.

| Command | Does |
|---|---|
| `just test` | Build and run every test |
| `just verify` | The tests under Bazel and under SwiftPM |
| `just modules` | Regenerate `Package.swift` and every `BUILD.bazel` |
| `just docs` | The DocC site into `.build/docs` |
| `just generate` | An Xcode project from the Bazel graph, in `xcode/` |

`AGENTS.md` describes the layout, the workflow and the house rules; `docs/agents/` holds its
step-by-step how-tos.

## License

Apache 2.0. See `LICENSE`.
