# Planted bugs for HTTPFieldValues; run with `just mutate HTTPFieldValues`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in
# Sources/HTTPFieldValues/<file> (or `nth=` picks one), and mode="stmt" replaces whole statements
# rather than an expression. Every mutant must be caught; one that survives needs a test, or a
# note here saying why it is equivalent to the original.
#
# The mutants cover Allow, ContentRange, Upgrade and the HTTP-date's 1900 floor (RFC 5322 §3.3).
# The rest of the module (HTTPFieldValue, the rest of RetryAfter, the authentication fields, the
# HTTP-date and list parsers) carries over with its tests unchanged; its mutants are a follow-up.
# Date(httpDate:receivedAt:) has no caller yet, so a mutant in it could only survive; it gets one
# with its first caller.
#
# Known equivalent mutants (they survive by design): none.
#
# HTTPFieldValues.pins.json beside this file names the tests that caught each mutant; `just mutate`
# writes it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a
# mutant before it counts as caught (120 by default).

TESTS = ["HTTPFieldValuesTests"]

A = "Allow/Allow.swift"
R = "ContentRange/ContentRange.swift"
U = "Upgrade/Upgrade.swift"
P = "Upgrade/Upgrade.Product.swift"
D = "Dates/Date+HTTPDate.swift"
T = "RetryAfter/RetryAfter.swift"

MUTANTS = [
    Mutant("allowuppercased", A, "HTTPRequest.Method($0)", "HTTPRequest.Method($0.uppercased())"),
    Mutant("allownospace", A, 'methods.map(\\.rawValue).joined(separator: ", ")', 'methods.map(\\.rawValue).joined(separator: ",")'),
    Mutant("allowfieldname", A, ".allow", ".accept"),
    Mutant("rangefirstequalslast", R, "first <= last", "first < last"),
    Mutant("rangelengthequalslast", R, "completeLength > positions.upperBound", "completeLength >= positions.upperBound"),
    Mutant("rangeanylength", R, "completeLength > positions.upperBound", "true"),
    Mutant("rangeanyunit", R, "unit.utf8.isToken", "true"),
    Mutant("rangestarzero", R, "UInt64?.none", "UInt64?.some(0)"),
    Mutant("rangeunknownwritten", R, 'completeLength.map { String($0) } ?? "*"', 'completeLength.map { String($0) } ?? "-"'),
    Mutant("rangeunsatisfiedslash", R, '"\\(unit) */\\(completeLength)"', '"\\(unit) *\\(completeLength)"'),
    Mutant("rangeequalscase", R, "lhs.unit.asciiLowercased == rhs.unit.asciiLowercased", "lhs.unit == rhs.unit"),
    Mutant("rangehashcase", R, "hasher.combine(unit.asciiLowercased)", "hasher.combine(unit)"),
    Mutant("rangeshiftoverflow", R, "!shiftOverflow", "true"),
    Mutant("rangesumoverflow", R, "!sumOverflow", "true"),
    Mutant("rangenonine", R, "(0x30 ... 0x39)", "(0x30 ... 0x38)"),
    Mutant("rangefieldname", R, ".contentRange", ".contentType"),
    Mutant("upgradenospace", U, 'products.map(\\.fieldValue).joined(separator: ", ")', 'products.map(\\.fieldValue).joined(separator: ",")'),
    # The doc comment's `.upgradeRequired` comes first.
    Mutant("upgradefieldname", U, ".upgrade", ".connection", nth=1),
    Mutant("productversiondropped", P, 'version.map { "\\(name)/\\($0)" } ?? name', "name"),
    Mutant("productanyversion", P, "version?.utf8.isToken ?? true", "true"),
    Mutant("productnoversion", P, "version?.utf8.isToken ?? true", "version?.utf8.isToken ?? false"),
    Mutant("productanyname", P, "name.utf8.isToken", "true"),
    Mutant("productequalscase", P, "lhs.name.asciiLowercased == rhs.name.asciiLowercased", "lhs.name == rhs.name"),
    Mutant("producthashcase", P, "hasher.combine(name.asciiLowercased)", "hasher.combine(name)"),
    Mutant("productslash", P, '"/".utf8', '"|".utf8'),
    # Restores the year-0000 floor: a date before 1900 is sent as written.
    Mutant("datefloor0000", D, "GregorianDateTime.earliestGeneratedSecondsSince1970", "GregorianDateTime.earliestSecondsSince1970"),
    Mutant("retryafterunfloored", T, "RetryAfter.httpDate($0.httpDatePrecision)", "RetryAfter.httpDate($0)"),
]
