import HTTPFieldValues
import HTTPTypes
import Testing

@Suite("Allow")
struct AllowTests {
    // MARK: Parsing

    @Test("GET, HEAD, PUT parses as the three methods, in order")
    func threeMethods() throws {
        let expected: [HTTPRequest.Method] = [.get, .head, .put]

        let actual = try Allow("GET, HEAD, PUT")

        #expect(actual.methods == expected)
    }

    @Test("One method parses as a list of one")
    func oneMethod() throws {
        let expected: [HTTPRequest.Method] = [.options]

        let actual = try Allow("OPTIONS")

        #expect(actual.methods == expected)
    }

    @Test("A value with no methods is the empty list, which allows none", arguments: ["", " ", ",", " ,\t, "])
    func noMethods(fieldValue: String) throws {
        let expected: [HTTPRequest.Method] = []

        let actual = try Allow(fieldValue)

        #expect(actual.methods == expected)
    }

    @Test("Whitespace around elements and empty elements anywhere are skipped")
    func whitespaceAndEmptyElements() throws {
        let expected: [HTTPRequest.Method] = [.get, .post]

        let actual = try Allow(" ,GET ,,\t POST\t, ")

        #expect(actual.methods == expected)
    }

    @Test("A method keeps the case it was written in, as method names are case-sensitive")
    func caseKept() throws {
        let expectedRawValue: String = "get"
        let get: HTTPRequest.Method = .get

        let actual = try Allow("get")

        #expect(actual.methods.map(\.rawValue) == [expectedRawValue])
        #expect(actual.methods != [get])
    }

    @Test("An extension method is any token", arguments: ["PROPFIND", "M-SEARCH", "x!#$%&'*+.^_`|~9"])
    func extensionMethod(fieldValue: String) throws {
        let expected = try #require(HTTPRequest.Method(fieldValue))

        let actual = try Allow(fieldValue)

        #expect(actual.methods == [expected])
    }

    @Test("A method listed twice is kept twice")
    func duplicateKept() throws {
        let expected: [HTTPRequest.Method] = [.get, .get]

        let actual = try Allow("GET, GET")

        #expect(actual.methods == expected)
    }

    @Test("An Allow field on two lines reads as one list")
    func twoLines() throws {
        let expected: [HTTPRequest.Method] = [.get, .head, .delete]
        var fields = HTTPFields()
        fields.append(HTTPField(name: .allow, value: "GET, HEAD"))
        fields.append(HTTPField(name: .allow, value: "DELETE"))

        let actual = try #require(try fields.value(Allow.self))

        #expect(actual.methods == expected)
    }

    @Test("A value that breaks the grammar throws MalformedAllow", arguments: [
        "GET HEAD", "GET;HEAD", "\"GET\"", "GET/1.1", "G@T", "GET,(HEAD)", "GET, HEAD x", "PUT\u{0}",
    ])
    func malformed(fieldValue: String) {
        #expect(throws: MalformedAllow()) { try Allow(fieldValue) }
    }

    // MARK: Serializing

    @Test("Methods serialize in order, separated by a comma and a space, and parse back")
    func serializes() throws {
        let expectedFieldValue: String = "GET, HEAD, PATCH"
        let expected = Allow([.get, .head, .patch])

        let actual = try Allow(expected.fieldValue)

        #expect(expected.fieldValue == expectedFieldValue)
        #expect(actual == expected)
    }

    @Test("No methods serialize as an empty value, which parses back to none")
    func emptySerializes() throws {
        let expectedFieldValue: String = ""
        let expected = Allow([])

        let actual = try Allow(expected.fieldValue)

        #expect(expected.fieldValue == expectedFieldValue)
        #expect(actual == expected)
    }

    @Test("The field name is Allow")
    func fieldName() {
        let expected: HTTPField.Name = .allow

        let actual = Allow.fieldName

        #expect(actual == expected)
    }
}
