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

MUTANTS = [
    Mutant("reasonphrase", E, '"\\(status.code)"', '"\\(status)"'),
    Mutant("methoddropped", E, "request.map { [$0.method.rawValue] } ?? []", "[]"),
    Mutant("methodlowercased", E, "$0.method.rawValue", "$0.method.rawValue.lowercased()"),
    Mutant("protocolname", E,
           'return "\\(Self.self)(\\(details.joined(separator: ", ")))"',
           'return "HTTPError(\\(details.joined(separator: ", ")))"', mode="stmt"),
    # The mutant before this one writes a second `", "`; the original's comes after it.
    Mutant("noseparatorspace", E, '", "', '","', nth=1),
]
