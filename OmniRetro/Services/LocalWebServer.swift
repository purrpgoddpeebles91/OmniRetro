//
//  LocalWebServer.swift
//  OmniRetro
//
//  A minimal HTTP/1.1 server bound to the loopback interface. EmulatorJS needs
//  the ROM and its save states at the same origin as the page, and 127.0.0.1
//  counts as a secure context in WebKit, so WebAssembly cores run there without
//  CORS or mixed-content restrictions.
//

import Foundation
import Network
import os

final class LocalWebServer {
    static let shared = LocalWebServer()

    private let logger = Logger(subsystem: "com.omniretro.server", category: "http")
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.omniretro.server.queue", qos: .userInitiated)
    private let lock = NSLock()

    /// Set by the player before loading /play.
    private var _session: PlayerSession?
    var session: PlayerSession? {
        get { lock.withLock { _session } }
        set { lock.withLock { _session = newValue } }
    }

    /// Set by a fantasy runtime before loading its page.
    private var _fantasySession: FantasySession?
    var fantasySession: FantasySession? {
        get { lock.withLock { _fantasySession } }
        set { lock.withLock { _fantasySession = newValue } }
    }

    private(set) var port: UInt16 = 0
    private var isStarting = false

    var baseURL: URL? {
        port == 0 ? nil : URL(string: "http://127.0.0.1:\(port)")
    }

    /// Starts once and returns the bound port.
    func start(completion: @escaping (UInt16?) -> Void) {
        lock.lock()
        if port != 0 {
            let existing = port
            lock.unlock()
            completion(existing)
            return
        }
        if isStarting {
            lock.unlock()
            // Another caller is already starting; poll briefly.
            queue.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.start(completion: completion)
            }
            return
        }
        isStarting = true
        lock.unlock()

        do {
            let parameters = NWParameters.tcp
            parameters.allowLocalEndpointReuse = true
            parameters.requiredInterfaceType = .loopback
            let listener = try NWListener(using: parameters, on: .any)
            self.listener = listener

            listener.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                switch state {
                case .ready:
                    let bound = listener.port?.rawValue ?? 0
                    self.lock.lock()
                    self.port = bound
                    self.isStarting = false
                    self.lock.unlock()
                    self.logger.info("listening on \(bound)")
                    completion(bound)
                case .failed(let error):
                    self.logger.error("listener failed: \(error.localizedDescription)")
                    self.lock.lock()
                    self.isStarting = false
                    self.lock.unlock()
                    completion(nil)
                default:
                    break
                }
            }

            listener.newConnectionHandler = { [weak self] connection in
                self?.handle(connection)
            }
            listener.start(queue: queue)
        } catch {
            logger.error("could not start: \(error.localizedDescription)")
            lock.lock(); isStarting = false; lock.unlock()
            completion(nil)
        }
    }

    // MARK: - Connection handling

    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        receive(on: connection, buffer: Data())
    }

    private func receive(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 128 * 1024) { [weak self] chunk, _, isComplete, error in
            guard let self else { return }
            if let error {
                self.logger.debug("receive error: \(error.localizedDescription)")
                connection.cancel()
                return
            }
            var accumulated = buffer
            if let chunk { accumulated.append(chunk) }

            if let request = HTTPRequest.parse(accumulated) {
                self.respond(to: request, on: connection)
                return
            }

            if isComplete {
                connection.cancel()
                return
            }
            // Guard against a runaway request header.
            if accumulated.count > 1_048_576 {
                self.send(status: 413, body: Data("Too large".utf8), on: connection)
                return
            }
            self.receive(on: connection, buffer: accumulated)
        }
    }

    private func respond(to request: HTTPRequest, on connection: NWConnection) {
        let method = request.method
        let parts = request.pathParts

        if parts.isEmpty || (parts.count == 1 && parts[0] == "index.html") {
            send(status: 200, contentType: "text/html; charset=utf-8",
                 body: Data(EmulatorPage.html(for: session).utf8), on: connection)
            return
        }

        func named(_ prefix: String) -> String? {
            guard parts.count == 2, parts[0] == prefix else { return nil }
            return parts[1]
        }

        switch method {
        case "GET":
            if parts == ["play"] {
                guard let session else {
                    send(status: 404, body: Data("No session".utf8), on: connection)
                    return
                }
                send(status: 200, contentType: "text/html; charset=utf-8",
                     body: Data(EmulatorPage.html(for: session).utf8), on: connection)
                return
            }
            if parts == ["health"] {
                send(status: 200, contentType: "text/plain", body: Data("ok".utf8), on: connection)
                return
            }
            if parts == ["fantasy", "chip8"] {
                let fantasy = fantasySession
                send(status: 200, contentType: "text/html; charset=utf-8",
                     body: Data(Chip8Page.html(
                        cartFileName: fantasy?.cartFileName,
                        title: fantasy?.title ?? "CHIP-8"
                     ).utf8), on: connection)
                return
            }
            if let name = named("cart") {
                serveFile(CartStore.url(forFileName: name),
                          contentType: "application/octet-stream", on: connection)
                return
            }
            if let name = named("rom") {
                serveFile(RomStore.romURL(forFileName: name),
                          contentType: RequestHandler.mimeType(for: name), on: connection)
                return
            }
            if let name = named("state") {
                guard RomStore.stateURL(forFileName: name).existsOnDisk else {
                    send(status: 404, body: Data("no state".utf8), on: connection)
                    return
                }
                serveFile(RomStore.stateURL(forFileName: name),
                          contentType: "application/octet-stream", on: connection)
                return
            }
            if let name = named("save") {
                guard RomStore.saveURL(forFileName: name).existsOnDisk else {
                    send(status: 404, body: Data("no save".utf8), on: connection)
                    return
                }
                serveFile(RomStore.saveURL(forFileName: name),
                          contentType: "application/octet-stream", on: connection)
                return
            }
            send(status: 404, body: Data("Not found".utf8), on: connection)

        case "POST":
            if let name = named("state") {
                write(request.body, to: RomStore.stateURL(forFileName: name), on: connection)
                return
            }
            if let name = named("save") {
                write(request.body, to: RomStore.saveURL(forFileName: name), on: connection)
                return
            }
            send(status: 404, body: Data("Not found".utf8), on: connection)

        default:
            send(status: 404, body: Data("Not found".utf8), on: connection)
        }
    }

    private func serveFile(_ url: URL, contentType: String, on connection: NWConnection) {
        guard let data = try? Data(contentsOf: url) else {
            send(status: 404, body: Data("missing".utf8), on: connection)
            return
        }
        send(status: 200, contentType: contentType, body: data, on: connection)
    }

    private func write(_ data: Data, to url: URL, on connection: NWConnection) {
        do {
            try data.write(to: url, options: .atomic)
            send(status: 200, contentType: "text/plain", body: Data("ok".utf8), on: connection)
        } catch {
            logger.error("write failed: \(error.localizedDescription)")
            send(status: 500, body: Data("write failed".utf8), on: connection)
        }
    }

    private func send(status: Int, contentType: String = "text/plain; charset=utf-8", body: Data, on connection: NWConnection) {
        var header = "HTTP/1.1 \(status) \(RequestHandler.reason(status))\r\n"
        header += "Content-Type: \(contentType)\r\n"
        header += "Content-Length: \(body.count)\r\n"
        header += "Cache-Control: no-store\r\n"
        header += "Access-Control-Allow-Origin: *\r\n"
        // Cross-origin isolation so SharedArrayBuffer (threaded cores) is available.
        header += "Cross-Origin-Opener-Policy: same-origin\r\n"
        header += "Cross-Origin-Embedder-Policy: credentialless\r\n"
        header += "Cross-Origin-Resource-Policy: cross-origin\r\n"
        header += "Connection: close\r\n\r\n"

        var payload = Data(header.utf8)
        payload.append(body)
        connection.send(content: payload, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

// MARK: - Parsing

struct HTTPRequest {
    let method: String
    let path: String
    let body: Data

    var pathParts: [String] {
        path.split(separator: "/", omittingEmptySubsequences: true)
            .map { String($0).removingPercentEncoding ?? String($0) }
    }

    /// Returns nil until the full request (headers and body) has arrived.
    static func parse(_ data: Data) -> HTTPRequest? {
        guard let headerEnd = data.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let headerData = data[data.startIndex..<headerEnd.lowerBound]
        guard let headerText = String(data: headerData, encoding: .utf8) else { return nil }

        var lines = headerText.components(separatedBy: "\r\n")
        guard !lines.isEmpty else { return nil }
        let requestLine = lines.removeFirst().split(separator: " ")
        guard requestLine.count >= 2 else { return nil }
        let method = String(requestLine[0])
        let path = String(requestLine[1])

        var contentLength = 0
        for line in lines {
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { continue }
            if parts[0].trimmingCharacters(in: .whitespaces).lowercased() == "content-length" {
                contentLength = Int(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0
            }
        }

        let bodyStart = headerEnd.upperBound
        let available = data.distance(from: bodyStart, to: data.endIndex)
        if available < contentLength { return nil }
        let body = data.subdata(in: bodyStart..<(bodyStart + contentLength))
        return HTTPRequest(method: method, path: path, body: body)
    }
}

enum RequestHandler {
    static func reason(_ status: Int) -> String {
        switch status {
        case 200: "OK"
        case 404: "Not Found"
        case 413: "Payload Too Large"
        case 500: "Internal Server Error"
        default: "OK"
        }
    }

    static func mimeType(for fileName: String) -> String {
        switch (fileName as NSString).pathExtension.lowercased() {
        case "gba", "gb", "gbc", "nes", "sfc", "smc", "md", "gen", "bin", "z64", "n64",
             "nds", "3ds", "vb", "pce", "lnx", "ngp", "ws", "col", "a26", "a78", "a52",
             "j64", "32x", "sms", "gg", "zip", "iso", "chd", "cue", "pbp", "d64", "adf":
            "application/octet-stream"
        default:
            "application/octet-stream"
        }
    }
}

extension URL {
    var existsOnDisk: Bool {
        FileManager.default.fileExists(atPath: path(percentEncoded: false))
    }
}

/// What the player page needs to boot a core.
struct PlayerSession: Equatable {
    let gameID: UUID
    let title: String
    let core: String
    let controlScheme: String
    let romFileName: String
    let stateFileName: String
    let accentHex: String
    let padStyle: PadStyle
    /// A state file exists on disk, so the page should offer it on boot.
    let hasState: Bool
}