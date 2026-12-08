/// A status that isn't a server error, 500 through 599, given to
/// ``HTTPServerError/init(request:response:data:url:)``, or a valid status, 100 through 599, given
/// to ``HTTPServerError/init(request:invalidStatusResponse:data:url:)``.
public struct NotServerErrorStatus: Error, Hashable, Sendable {
    /// Creates the error.
    public init() {}
}
