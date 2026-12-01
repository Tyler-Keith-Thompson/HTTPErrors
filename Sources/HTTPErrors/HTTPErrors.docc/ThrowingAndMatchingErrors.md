# Throwing and matching errors

Build an error from the response that carried an error status, throw it, and match it by status.

## Overview

The errors carry no HTTP client, so the code that receives a response builds one, whether it's a
client library, a proxy or a server calling another service. Each error type has one throwing
initializer, which takes the request, the response, the body and the URL the response came from:

```swift
let error = try HTTPServerError(
    request: request,
    response: response,
    data: body,
    url: responseURL
)
```

The initializer throws ``/HTTPErrorModule/NotServerErrorStatus`` when the status isn't 500
through 599, and ``/HTTPErrorModule/HTTPClientError``'s throws
``/HTTPErrorModule/NotClientErrorStatus`` for a status outside 400 through 499. Any code in the
class builds an error, including one HTTPTypes doesn't name. Read `response.status.kind` first to
pick the type:

```swift
switch response.status.kind {
case .clientError:
    throw try HTTPClientError(request: request, response: response, data: body, url: responseURL)
case .serverError:
    throw try HTTPServerError(request: request, response: response, data: body, url: responseURL)
default:
    return body
}
```

### Match a status

Equality compares the status alone, so a named constant matches a thrown error whatever it
carries. Name the constant in a `catch`:

```swift
do {
    return try loadProfile()
} catch HTTPClientError.notFound {
    return nil
} catch HTTPServerError.serviceUnavailable {
    return cachedProfile
}
```

Catch `any HTTPError` to handle every error status in one place. The error still carries the
response, so its header fields, such as `Retry-After`, and its body are there to act on.

### Log an error

An error's description is its type, status code and the request's method, such as
`HTTPClientError(404, GET)`. The request's path, query and header fields and the response body
are left out, because they may hold user data, so `"\(error)"` is safe to log.
