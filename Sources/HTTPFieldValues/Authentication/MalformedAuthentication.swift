/// An authentication field value or part RFC 9110 §11 does not allow: a value of `Authorization`,
/// `Proxy-Authorization`, `WWW-Authenticate` or `Proxy-Authenticate` that doesn't follow its
/// grammar, or a scheme, token68, parameter or Basic user-pass that can't be sent.
///
/// ``WWWAuthenticate``, ``ProxyAuthenticate``, ``Challenge`` and ``AuthenticationParameter`` throw
/// it, and so do types for `Authorization` and `Proxy-Authorization`.
public struct MalformedAuthentication: Error, Hashable, Sendable {
    /// Creates the error.
    public init() {}
}
