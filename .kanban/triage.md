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
- N6. Header-field values beyond what an error's status defines. The typed values RFC 9110 and its
  companions define for a 4xx's or 5xx's response (`Retry-After`, `WWW-Authenticate`,
  `Proxy-Authenticate`, `Allow`, `Content-Range`, `Upgrade`) are in scope: their parsers live in the
  `HTTPFieldValues` module, moved down from RESTService, which re-exports them. Other fields
  (`Cache-Control`, `Link`, conditional-request fields, rate-limit fields) stay in RESTService.
- N7. Logging or reporting errors. The package defines values; callers decide what to log.

## Rules a request must fit
- Dependencies are Foundation, swift-http-types (HTTPTypes) and swift-parsing (imported `internal`,
  for the header-field parsers) alone in the library; tests may add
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
- D4. The named constants follow the IANA HTTP Status Code Registry (RFC 9110 §16.2.1): one per
  registered 4xx and 5xx code, named after its registered reason phrase (`.paymentRequired`,
  `.locked`, `.insufficientStorage`, …), leaving out codes the registry marks unused (418) or
  obsoleted (510). Unregistered codes (599, 420) get no constant; an error built from one still
  works and matches by status. Rejected: only RESTService's current set (misses registered codes
  such as 402, 423, 507) and adding unregistered but common codes (not in the spec, and a name
  once public can't be taken back).
- D5. `NotClientErrorStatus` and `NotServerErrorStatus` stay payload-free, as the template's error
  rule says: the caller already holds the response it passed in, so the status adds nothing.
  Rejected: carrying the offending status.
- D6. The package stays on 0.0.x patch releases until RESTService has shipped on it, then declares
  1.0.0. Semantic Versioning keeps 0.y.z for an API that may still change, and RESTService's switch
  is what shows this API is stable. Rejected: declaring 1.0.0 before RESTService depends on it.
- D7. Errors are built only from a full response, through each type's throwing initializer. A
  caller reads a status's class with HTTPTypes' own `HTTPResponse.Status.kind`; no helper on
  `Status` builds an error. Per RFC 9110 §15, a client treats an unrecognized code as the x00 of
  its class, so any code from 400 through 499 builds an `HTTPClientError` and any from 500
  through 599 an `HTTPServerError`, registered or not. Rejected: `Status` helpers that build the
  matching error type (a second spelling of the initializers, and the statuses alone lack the
  request and response an error carries).
- D8. An exception to D7: `HTTPServerError` has a second throwing initializer,
  `init(request:invalidStatusResponse:data:url:)`, for a response whose status code is below 100 or
  above 599. RFC 9110 §15 has a client treat that response as a 500, so the error's `status` is 500
  while its `response` keeps the code that arrived, and it matches `.internalServerError`. It
  throws `NotServerErrorStatus` for a valid code (100 through 599). RESTService throws this error
  today (REST-107) and must keep doing so once it re-exports this package (D3). Rejected: letting
  the main initializer take invalid codes (a 600 would silently become a 500 where the caller
  passed what it thought was a 5xx) and leaving it to RESTService (it would need its own error
  type, breaking the re-export).

## Open questions
None.
