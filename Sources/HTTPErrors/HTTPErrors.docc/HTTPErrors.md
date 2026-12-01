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
import HTTPErrors

let greeting = try Greeting(name: "Ada").formal().punctuated(with: "!")
print(greeting.text)  // Good day, Ada!
```

## Topics

### Modules

- ``/Greetings``
