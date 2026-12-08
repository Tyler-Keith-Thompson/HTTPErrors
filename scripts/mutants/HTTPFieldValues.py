# Planted bugs for HTTPFieldValues; run with `just mutate HTTPFieldValues`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in
# Sources/HTTPFieldValues/<file> (or `nth=` picks one), and mode="stmt" replaces whole statements
# rather than an expression. Every mutant must be caught; one that survives needs a test, or a
# note here saying why it is equivalent to the original.
#
# The mutants cover Allow, ContentRange, Upgrade, the HTTP-date's 1900 floor (RFC 5322 §3.3), how
# HTTPFields.value(_:context:) joins lines, and the obs-text path (ISOLatin1FieldValue, RFC 9110
# §5.5). The rest of the module (the rest of RetryAfter, the authentication grammar, the HTTP-date
# and list parsers) carries over with its tests unchanged; its mutants are a follow-up.
#
# WWWAuthenticate's and ProxyAuthenticate's equality and hashing are synthesized, so the flag's part
# in them has no code to plant a bug in; the flag's default and the initializer that sets it do,
# and the inequality tests catch those.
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
V = "HTTPFields+HTTPFieldValue.swift"
F = "ISOLatin1FlaggedFieldValue.swift"
W = "Authentication/WWWAuthenticate.swift"
X = "Authentication/ProxyAuthenticate.swift"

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
    # Lines joined for every type: Cookie's separator, and every line rather than the first.
    Mutant("cookiecomma", V, 'Value.fieldName == .cookie ? "; " : ", "', '", "'),
    Mutant("joinfirstonly", V, "fields.count == 1", "true"),
    # The obs-text path: which fields take it, how their bytes become text, and how it is sent.
    Mutant("isolatin1nevercast", V, "Value.self as? any ISOLatin1FieldValue.Type", "Optional<any ISOLatin1FieldValue.Type>.none"),
    Mutant("isolatin1forutf8", V, "!fields.allSatisfy(\\.isUTF8)", "true"),
    Mutant("setvaluesendsutf8", V, "[HTTPField(name: Value.fieldName, value: bytes)]", "[HTTPField(name: Value.fieldName, value: value.fieldValue)]"),
    Mutant("isutf8asciionly", V, "!transcode(bytes.makeIterator(), from: UTF8.self, to: UTF32.self, stoppingOnError: true, into: { _ in })", "false"),
    Mutant("isutf8always", V, "bytes.allSatisfy { $0 < 0x80 }", "true"),
    Mutant("isolatin1separator", V, "separator.unicodeScalars", '",".unicodeScalars'),
    Mutant("isolatin1scalarascii", V, "Unicode.Scalar($0)", "Unicode.Scalar($0 & 0x7F)"),
    Mutant("isolatin1bytesascii", F, "scalar.value <= 0xFF", "scalar.value <= 0x7F"),
    Mutant("flagnotset", F, "isISOLatin1 = true", "isISOLatin1 = false", mode="stmt"),
    Mutant("bytesunflagged", F, "isISOLatin1 ? fieldValue.isoLatin1Bytes : nil", "fieldValue.isoLatin1Bytes"),
    Mutant("wwwflagdefault", W, "false", "true"),
    Mutant("wwwinitunflagged", W, "try self.init(flaggingISOLatin1FieldValue: fieldValue, context: context)", "try self.init(fieldValue, context: context)", mode="stmt"),
    Mutant("wwwbytesnil", W, "flaggedISOLatin1FieldValueBytes", "[UInt8]?.none"),
    Mutant("proxyflagdefault", X, "false", "true"),
    Mutant("proxyinitunflagged", X, "try self.init(flaggingISOLatin1FieldValue: fieldValue, context: context)", "try self.init(fieldValue, context: context)", mode="stmt"),
    Mutant("proxybytesnil", X, "flaggedISOLatin1FieldValueBytes", "[UInt8]?.none"),
]
