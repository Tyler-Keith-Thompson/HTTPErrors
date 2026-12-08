# ``HTTPErrors``

Typed HTTP error statuses: `HTTPClientError` for 4xx, `HTTPServerError` for 5xx, both an `HTTPError`.

## Overview

Each error carries the status, the request, the response, the body and the final URL, and its
description leaves out user data. The types build on swift-http-types' `HTTPResponse.Status`,
`HTTPRequest` and `HTTPResponse`, and no HTTP client is attached, so any client or server can throw
and match the same errors.

`import HTTPErrors` imports every module. Each module also has its own documentation and can be
imported on its own.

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

## Topics

### Essentials

- <doc:ThrowingAndMatchingErrors>

### Error statuses

- ``/HTTPErrorModule/HTTPError``
- ``/HTTPErrorModule/HTTPClientError``
- ``/HTTPErrorModule/HTTPServerError``

### Statuses outside a class

- ``/HTTPErrorModule/NotClientErrorStatus``
- ``/HTTPErrorModule/NotServerErrorStatus``

### What each status carries

- ``/HTTPErrorModule/HTTPClientError/Details``
- ``/HTTPErrorModule/HTTPServerError/Details``

### Header fields

- ``/HTTPFieldValues/HTTPFieldValue``
- ``/HTTPFieldValues/ISOLatin1FieldValue``
- ``/HTTPFieldValues/RetryAfter``
- ``/HTTPFieldValues/WWWAuthenticate``
- ``/HTTPFieldValues/ProxyAuthenticate``
- ``/HTTPFieldValues/Allow``
- ``/HTTPFieldValues/ContentRange``
- ``/HTTPFieldValues/Upgrade``

### Modules

- ``/HTTPErrorModule``
- ``/HTTPFieldValues``
