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
]
