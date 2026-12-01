# HTTPErrors: triage charter

## What it is
Typed HTTP error statuses for Swift: a server's 4xx answer is an `HTTPClientError`, its 5xx answer an
`HTTPServerError`, and both conform to the `HTTPError` protocol. Each error carries the status, the
request, the response, the body and the final URL, and its description leaves out user data. It is
built on Apple's swift-http-types with no HTTP client attached, so any client or server can throw and
match the same errors. It optimizes for a small, stable public API that RESTService and other clients
and servers share.

## In scope
- The `HTTPError` protocol, `HTTPClientError` (4xx) and `HTTPServerError` (5xx), and their named
  status constants (`.notFound`, `.serviceUnavailable`, …) for matching.
- `NotClientErrorStatus` and `NotServerErrorStatus`, thrown when an error is built from a status
  outside its class.
- What each error carries (status, `HTTPRequest`, `HTTPResponse`, body `Data`, final `URL`), its
  equality and hashing, and a `description` that leaves out user data.
- Conveniences over those values that need nothing but Foundation and HTTPTypes (reading a status
  class, building an error from a response).
- Tests (hand-worked, property-based with swift-property-based and SwiftPRNG), DocC, README, CI on
  every platform RESTService supports, Linux included.

## Not in scope
- N1. An HTTP client, transport or request execution. The package stays client-free so anyone can
  depend on it. Belongs in RESTService or another client.
- N2. Errors for a client's own failures (no connection, timeouts, decoding, invalid URL). Those are
  RESTServiceError's job, in RESTService.
- N3. ProblemDetails (RFC 9457) and other parsing of an error body. RESTService builds it on top of
  `HTTPError`.
- N4. Typed errors for statuses below 400 (1xx, 2xx, 3xx). A redirect or success is not an error here.
- N5. Server-framework integration (Vapor, Hummingbird middleware, response encoding). The errors
  are framework-neutral; an adapter belongs in the server or a package of its own.
- N6. Typed header-field values (`Retry-After`, `WWW-Authenticate` parsing). RESTService owns header
  parsing; an error exposes the `HTTPResponse` so a caller can read them.
- N7. Logging or reporting errors. The package defines values; callers decide what to log.

## Rules a request must fit
- Dependencies are Foundation and swift-http-types (HTTPTypes) alone in the library; tests may add
  swift-property-based and SwiftPRNG. A request that adds a runtime dependency is out of shape.
- `description` (and anything else a log or `"\(error)"` might print) never includes the request's
  path, query or header fields, or the response body: those may hold user data.
- Equality compares the status alone, so a named constant matches a thrown error whatever it carries.
- Public types are value types; an initializer that can fail throws a typed error (AGENTS.md, Errors).
- Every platform RESTService supports keeps building and passing, Linux included.
- Public API changes stay compatible with RESTService's re-export, so its callers' code is unchanged.

## Belongs elsewhere
- Client behaviour, retries, transports, RESTServiceError, ProblemDetails, header parsing →
  RESTService (github.com/Tyler-Keith-Thompson/RESTService).
- Template, build or CI machinery shared by every project → ProjectTemplate.

## Kinds, labels and Ready
- feature: new or changed API or behaviour of the error types. docs: README, DocC, doc comments.
  bug: an error type behaves against its docs or this charter. friction: something in the
  project's tooling or API that cost an agent time.
- Ready means: the change fits the rules above, names the types it touches, and has acceptance
  criteria a test or command can show.

## Decisions
- D1. The protocol over two structs stays (rather than one error type): a `catch` can take one class
  alone (`catch let e as HTTPClientError`), and `any HTTPError` takes both.
- D2. Errors carry a payload (request, response, body, URL) on purpose, departing from the template's
  payload-free rule: a 4xx's or 5xx's header fields and body are what the caller acts on.
- D3. The code is copied from RESTService's `Sources/RESTService/Errors/` with its tests; once this
  package ships, RESTService depends on it, deletes its copies and re-exports the module. Work on
  that switch inside RESTService is filed there, not here.

## Open questions
- Should the named status constants cover every 4xx and 5xx code HTTPTypes names, only the ones
  RESTService already has, or also unregistered but common codes (such as 429's neighbours or 599)?
- Should `NotClientErrorStatus` and `NotServerErrorStatus` carry the offending status, or stay
  payload-free as the template's error rule says?
- Should the package declare 1.0.0 (a stable API) before RESTService switches to it, or stay on 0.0.x
  patch releases until RESTService has shipped on it?
- Should an `HTTPError` offer a status-class check on any status (for example `HTTPResponse.Status`
  helpers that build the matching error type), or only initializers from a full response?
