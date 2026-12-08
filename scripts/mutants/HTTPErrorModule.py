# Planted bugs for HTTPErrorModule; run with `just mutate HTTPErrorModule`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in
# Sources/HTTPErrorModule/<file> (or `nth=` picks one), and mode="stmt" replaces whole statements
# rather than an expression. Every mutant must be caught; one that survives needs a test, or a
# note here saying why it is equivalent to the original.
#
# NotClientErrorStatus and NotServerErrorStatus hold no code to mutate: an empty initializer and
# synthesized Hashable conformances.
#
# Known equivalent mutants (they survive by design): none.
#
# HTTPErrorModule.pins.json beside this file names the tests that caught each mutant; `just mutate`
# writes it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a
# mutant before it counts as caught (120 by default).

TESTS = ["HTTPErrorModuleTests"]

E = "HTTPError.swift"
C = "HTTPClientError.swift"
S = "HTTPServerError.swift"
CD = "HTTPClientError.Details.swift"
SD = "HTTPServerError.Details.swift"

MUTANTS = [
    Mutant("reasonphrase", E, '"\\(status.code)"', '"\\(status)"'),
    Mutant("methoddropped", E, "request.map { [$0.method.rawValue] } ?? []", "[]"),
    Mutant("methodlowercased", E, "$0.method.rawValue", "$0.method.rawValue.lowercased()"),
    Mutant("protocolname", E,
           'return "\\(Self.self)(\\(details.joined(separator: ", ")))"',
           'return "HTTPError(\\(details.joined(separator: ", ")))"', mode="stmt"),
    # The mutant before this one writes a second `", "`; the original's comes after it.
    Mutant("noseparatorspace", E, '", "', '","', nth=1),
    Mutant("clientguardinverted", C, "response.status.kind == .clientError", "response.status.kind != .clientError"),
    Mutant("clientguardserver", C, "response.status.kind == .clientError", "response.status.kind == .serverError"),
    Mutant("clientguardnofloor", C, "response.status.kind == .clientError", "response.status.code < 500"),
    Mutant("clientguardnoceiling", C, "response.status.kind == .clientError", "response.status.code >= 400"),
    Mutant("clientequalsdata", C, "lhs.status == rhs.status", "lhs.data == rhs.data"),
    Mutant("clientequalsalways", C, "lhs.status == rhs.status", "true"),
    Mutant("clientpatternalways", C, "(error as? Self) == pattern", "true"),
    Mutant("clientpaymentcode", C, 'HTTPResponse.Status(code: 402, reasonPhrase: "Payment Required")',
           'HTTPResponse.Status(code: 403, reasonPhrase: "Payment Required")'),
    Mutant("clientlockedcode", C, 'HTTPResponse.Status(code: 423, reasonPhrase: "Locked")',
           'HTTPResponse.Status(code: 422, reasonPhrase: "Locked")'),
    Mutant("clientdependencycode", C, 'HTTPResponse.Status(code: 424, reasonPhrase: "Failed Dependency")',
           'HTTPResponse.Status(code: 425, reasonPhrase: "Failed Dependency")'),
    Mutant("clientnamedcode", C, "Self(status: .notFound)", "Self(status: .gone)"),
    Mutant("clientdatadropped", C, "self.data = data", "self.data = Data()", mode="stmt"),
    Mutant("clienturlwrong", C, "self.url = url", "self.url = URL(fileURLWithPath: \"/\")", mode="stmt"),
    Mutant("clienthashdata", C, "hasher.combine(status)", "hasher.combine(data)"),
    Mutant("clientstatusfixed", C, "status = response.status", "status = .badRequest", mode="stmt"),
    Mutant("clientrequestdropped", C, "self.request = request", "self.request = nil", mode="stmt"),
    Mutant("clientresponsedropped", C, "self.response = response", "self.response = nil", mode="stmt"),
    # Each phrase mutant follows its constant's code mutant, which writes the phrase a second time;
    # the original's is the later one.
    Mutant("clientpaymentphrase", C, '"Payment Required"', '"Payment Needed"', nth=1),
    Mutant("clientlockedphrase", C, '"Locked"', '"Unlocked"', nth=1),
    Mutant("clientdependencyphrase", C, '"Failed Dependency"', '"Failed Dependencies"', nth=1),
    Mutant("serverguardinverted", S, "response.status.kind == .serverError", "response.status.kind != .serverError"),
    Mutant("serverguardclient", S, "response.status.kind == .serverError", "response.status.kind == .clientError"),
    Mutant("serverguardnoceiling", S, "response.status.kind == .serverError", "response.status.code >= 500"),
    Mutant("serverguardnofloor", S, "response.status.kind == .serverError", "response.status.code < 600"),
    Mutant("serverequalsdata", S, "lhs.status == rhs.status", "lhs.data == rhs.data"),
    Mutant("serverequalsalways", S, "lhs.status == rhs.status", "true"),
    Mutant("serverhashdata", S, "hasher.combine(status)", "hasher.combine(data)"),
    Mutant("serverpatternalways", S, "(error as? Self) == pattern", "true"),
    Mutant("servervariantcode", S, 'HTTPResponse.Status(code: 506, reasonPhrase: "Variant Also Negotiates")',
           'HTTPResponse.Status(code: 505, reasonPhrase: "Variant Also Negotiates")'),
    Mutant("serverstoragecode", S, 'HTTPResponse.Status(code: 507, reasonPhrase: "Insufficient Storage")',
           'HTTPResponse.Status(code: 508, reasonPhrase: "Insufficient Storage")'),
    Mutant("serverloopcode", S, 'HTTPResponse.Status(code: 508, reasonPhrase: "Loop Detected")',
           'HTTPResponse.Status(code: 509, reasonPhrase: "Loop Detected")'),
    # As for the client's constants, the original phrase is the later of two.
    Mutant("servervariantphrase", S, '"Variant Also Negotiates"', '"Variant Negotiates"', nth=1),
    Mutant("serverstoragephrase", S, '"Insufficient Storage"', '"Storage Full"', nth=1),
    Mutant("serverloopphrase", S, '"Loop Detected"', '"Loop Found"', nth=1),
    Mutant("servernamedcode", S, "Self(status: .serviceUnavailable)", "Self(status: .badGateway)"),
    # The initializers delegate to the private memberwise one, so a field a public initializer
    # passes wrong is a statement mutant on its whole delegating call.
    Mutant("serverstatusfixed", S, "self.init(status: response.status, request: request, response: response, data: data, url: url)",
           "self.init(status: .badGateway, request: request, response: response, data: data, url: url)", mode="stmt"),
    Mutant("invalidguardinverted", S, "response.status.kind == .invalid", "response.status.kind != .invalid"),
    Mutant("invalidguardnofloor", S, "response.status.kind == .invalid", "response.status.code > 599"),
    Mutant("invalidguardnoceiling", S, "response.status.kind == .invalid", "response.status.code < 100"),
    Mutant("invalidguardserver", S, "response.status.kind == .invalid", "response.status.kind == .serverError"),
    Mutant("invalidstatuskept", S, "self.init(status: .internalServerError, request: request, response: response, data: data, url: url)",
           "self.init(status: response.status, request: request, response: response, data: data, url: url)", mode="stmt"),
    Mutant("invalidstatusunavailable", S, "self.init(status: .internalServerError, request: request, response: response, data: data, url: url)",
           "self.init(status: .serviceUnavailable, request: request, response: response, data: data, url: url)", mode="stmt"),
    Mutant("invalidrequestdropped", S, "self.init(status: .internalServerError, request: request, response: response, data: data, url: url)",
           "self.init(status: .internalServerError, request: nil, response: response, data: data, url: url)", mode="stmt"),
    Mutant("invalidresponsedropped", S, "self.init(status: .internalServerError, request: request, response: response, data: data, url: url)",
           "self.init(status: .internalServerError, request: request, response: nil, data: data, url: url)", mode="stmt"),
    Mutant("invaliddatadropped", S, "self.init(status: .internalServerError, request: request, response: response, data: data, url: url)",
           "self.init(status: .internalServerError, request: request, response: response, data: Data(), url: url)", mode="stmt"),
    Mutant("invalidurlwrong", S, "self.init(status: .internalServerError, request: request, response: response, data: data, url: url)",
           "self.init(status: .internalServerError, request: request, response: response, data: data, url: URL(fileURLWithPath: \"/\"))", mode="stmt"),
    Mutant("serverrequestdropped", S, "self.request = request", "self.request = nil", mode="stmt"),
    Mutant("serverresponsedropped", S, "self.response = response", "self.response = nil", mode="stmt"),
    Mutant("serverdatadropped", S, "self.data = data", "self.data = Data()", mode="stmt"),
    Mutant("serverurlwrong", S, "self.url = url", "self.url = URL(fileURLWithPath: \"/\")", mode="stmt"),
    # The epoch and other mutants come before the nil ones: each wraps the case's whole value, so
    # it must see the original text, and the nil mutants then find the field call inside it.
    Mutant("detailstoomanyepoch", CD, ".tooManyRequests(field(RetryAfter.self, context: receivedAt))",
           ".tooManyRequests(field(RetryAfter.self, context: Date(timeIntervalSince1970: 0)))"),
    Mutant("detailstoomanyother", CD, ".tooManyRequests(field(RetryAfter.self, context: receivedAt))", ".other"),
    Mutant("detailsunauthorizednil", CD, "field(WWWAuthenticate.self, context: ())", "nil"),
    Mutant("detailsallownil", CD, "field(Allow.self, context: ())", "nil"),
    Mutant("detailsproxynil", CD, "field(ProxyAuthenticate.self, context: ())", "nil"),
    Mutant("detailscontentrangenil", CD, "field(ContentRange.self, context: ())", "nil"),
    Mutant("detailsupgradenil", CD, "field(Upgrade.self, context: ())", "nil"),
    # Two cases read Retry-After with receivedAt; the first is 413's, the second 429's.
    Mutant("detailstoolargenil", CD, "field(RetryAfter.self, context: receivedAt)", "nil", nth=0),
    Mutant("detailstoomanynil", CD, "field(RetryAfter.self, context: receivedAt)", "nil", nth=1),
    # A statement mutant: `try?` can't stand to the right of the ternary an expression mutant
    # writes. The if expression is the function's result.
    Mutant("detailsclientnoresponse", CD, "try? response?.headerFields.value(type, context: context)", "nil", mode="stmt"),
    Mutant("detailsunavailableepoch", SD, ".serviceUnavailable(field(RetryAfter.self, context: receivedAt))",
           ".serviceUnavailable(field(RetryAfter.self, context: Date(timeIntervalSince1970: 0)))"),
    Mutant("detailsunavailableother", SD, ".serviceUnavailable(field(RetryAfter.self, context: receivedAt))", ".other"),
    Mutant("detailsunavailablenil", SD, "field(RetryAfter.self, context: receivedAt)", "nil"),
    Mutant("detailsservernoresponse", SD, "try? response?.headerFields.value(type, context: context)", "nil", mode="stmt"),
    # A nil request, body or URL left out of the initializer stays nil rather than being filled in.
    # Each follows its field's dropped or wrong mutant, whose else block holds the one original.
    Mutant("clientrequestdefault", C, "self.request = request",
           'self.request = request ?? HTTPRequest(method: .get, scheme: "https", authority: "example.com", path: "/")',
           mode="stmt"),
    Mutant("clientdatadefault", C, "self.data = data", "self.data = data ?? Data()", mode="stmt"),
    Mutant("clienturldefault", C, "self.url = url", 'self.url = url ?? URL(fileURLWithPath: "/")', mode="stmt"),
    Mutant("serverrequestdefault", S, "self.request = request",
           'self.request = request ?? HTTPRequest(method: .get, scheme: "https", authority: "example.com", path: "/")',
           mode="stmt"),
    Mutant("serverdatadefault", S, "self.data = data", "self.data = data ?? Data()", mode="stmt"),
    Mutant("serverurldefault", S, "self.url = url", 'self.url = url ?? URL(fileURLWithPath: "/")', mode="stmt"),
]
