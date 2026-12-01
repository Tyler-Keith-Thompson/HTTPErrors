# HTTPErrors

Typed HTTP error statuses for Swift. A server's 4xx answer is an `HTTPClientError` and its 5xx
answer is an `HTTPServerError`, and both conform to the `HTTPError` protocol, so one
`catch let error as any HTTPError` handles either, and named constants such as `.notFound` let you
match a specific status. Each error carries the status, the request, the response, the body and
the final URL, and its description leaves out user data. HTTPErrors is built on Apple's
[swift-http-types](https://github.com/apple/swift-http-types) with no HTTP client attached, so any
client or server can throw and match the same errors. It started as the error types of
[RESTService](https://github.com/Tyler-Keith-Thompson/RESTService), which re-exports it.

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
    // .product(name: "Greetings", package: "HTTPErrors"),
]),
```

## Usage

Every example here is a test in `Tests/HTTPErrorsTests`, so it cannot drift from the code.

```swift
import HTTPErrors

let greeting = try Greeting(name: "Ada").formal().punctuated(with: "!")
print(greeting.text)  // Good day, Ada!
```

## Modules

| Module | Holds |
|---|---|
| `Greetings` | `Greeting`: a greeting composed from a name and modifiers |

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
