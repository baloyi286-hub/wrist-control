import Foundation

struct BridgeClient {
    enum BridgeError: LocalizedError {
        case invalidAddress, missingToken, rejected(String)
        var errorDescription: String? {
            switch self {
            case .invalidAddress: return "Enter a private IPv4 address and port, e.g. 192.168.1.10:8766."
            case .missingToken: return "Enter the token printed by the bridge."
            case .rejected(let message): return message
            }
        }
    }
    static func endpoint(_ input: String) -> URL? {
        guard let parts = URLComponents(string: "http://" + input.trimmingCharacters(in: .whitespacesAndNewlines)),
              let host = parts.host, let port = parts.port, (1...65535).contains(port),
              parts.user == nil, parts.password == nil, parts.path.isEmpty,
              parts.query == nil, parts.fragment == nil else { return nil }
        let bytes = host.split(separator: ".").compactMap { UInt8($0) }
        guard bytes.count == 4, host.split(separator: ".").count == 4 else { return nil }
        guard bytes[0] == 10 || (bytes[0] == 172 && (16...31).contains(bytes[1])) ||
                (bytes[0] == 192 && bytes[1] == 168) else { return nil }
        return URL(string: "http://\(host):\(port)/command")
    }
    static func send(_ command: RemoteCommand?, address: String, token: String) async throws -> String {
        guard var url = endpoint(address) else { throw BridgeError.invalidAddress }
        guard !token.isEmpty else { throw BridgeError.missingToken }
        if command == nil { url = url.deletingLastPathComponent().appendingPathComponent("health") }
        var request = URLRequest(url: url, timeoutInterval: 6)
        request.httpMethod = command == nil ? "GET" : "POST"
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        if let command {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(["command": command.rawValue])
        }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 8
        let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        let decoded = try? JSONDecoder().decode(Reply.self, from: data)
        guard (response as? HTTPURLResponse)?.statusCode == 200, let decoded, decoded.ok else {
            throw BridgeError.rejected(decoded?.message ?? "Bridge did not accept command")
        }
        return decoded.message
    }
    private struct Reply: Decodable { let ok: Bool; let message: String }
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}
