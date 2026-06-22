import Foundation

enum CallLogStore {
    private static let queue = DispatchQueue(label: "labo.call-log-store")
    private static let maxStoredEntries = 4
    private static let entryDelimiter = "============================================================"

    static func append(title: String, body: String, date: Date = Date()) {
        queue.async {
            do {
                try purgeLogs(except: date)
                let entry = """

                ============================================================
                \(timestampFormatter.string(from: date))
                \(title)
                ------------------------------------------------------------
                \(body)
                ============================================================

                """
                let data = Data(entry.utf8)
                let url = try logURL(for: date)
                if FileManager.default.fileExists(atPath: url.path) {
                    let handle = try FileHandle(forWritingTo: url)
                    try handle.seekToEnd()
                    try handle.write(contentsOf: data)
                    try handle.close()
                } else {
                    try data.write(to: url, options: [.atomic])
                }
                try trimLogFile(at: url)
            } catch {
                print("CallLogStore append failed: \(error)")
            }
        }
    }

    static func readToday() -> String {
        queue.sync {
            do {
                let date = Date()
                try purgeLogs(except: date)
                let url = try logURL(for: date)
                guard FileManager.default.fileExists(atPath: url.path) else {
                    return "今天暂无调用日志。"
                }
                let text = try String(contentsOf: url, encoding: .utf8)
                return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "今天暂无调用日志。" : text
            } catch {
                return "读取调用日志失败：\(error.localizedDescription)"
            }
        }
    }

    static func requestDump(_ request: URLRequest) -> String {
        var lines: [String] = []
        lines.append("URL: \(request.url?.absoluteString ?? "")")
        lines.append("Method: \(request.httpMethod ?? "")")
        lines.append("Timeout: \(request.timeoutInterval)")
        lines.append("Headers:")
        for (key, value) in (request.allHTTPHeaderFields ?? [:]).sorted(by: { $0.key < $1.key }) {
            lines.append("\(key): \(value)")
        }
        lines.append("Body:")
        lines.append(dataDump(request.httpBody))
        return lines.joined(separator: "\n")
    }

    static func responseDump(_ response: URLResponse?, data: Data?) -> String {
        var lines: [String] = []
        if let httpResponse = response as? HTTPURLResponse {
            lines.append("Status: \(httpResponse.statusCode)")
            lines.append("Response URL: \(httpResponse.url?.absoluteString ?? "")")
            lines.append("Headers:")
            for (key, value) in httpResponse.allHeaderFields.sorted(by: { "\($0.key)" < "\($1.key)" }) {
                lines.append("\(key): \(value)")
            }
        } else {
            lines.append("Response: \(String(describing: response))")
        }
        lines.append("Body:")
        lines.append(dataDump(data))
        return lines.joined(separator: "\n")
    }

    static func webSocketMessageDump(_ message: URLSessionWebSocketTask.Message) -> String {
        switch message {
        case .string(let text):
            return text
        case .data(let data):
            return dataDump(data)
        @unknown default:
            return "<unknown websocket message>"
        }
    }

    static func dataDump(_ data: Data?) -> String {
        guard let data else { return "" }
        if let text = String(data: data, encoding: .utf8) {
            return text
        }
        return data.base64EncodedString()
    }

    private static func trimLogFile(at url: URL) throws {
        let text = try String(contentsOf: url, encoding: .utf8)
        let entries = logEntries(from: text)
        guard entries.count > maxStoredEntries else { return }
        let trimmed = entries.suffix(maxStoredEntries).joined(separator: "\n\n")
        try trimmed.write(to: url, atomically: true, encoding: .utf8)
    }

    private static func logEntries(from text: String) -> [String] {
        var entries: [String] = []
        var searchStart = text.startIndex

        while let start = text.range(of: entryDelimiter, range: searchStart..<text.endIndex) {
            let bodyStart = start.upperBound
            guard let end = text.range(of: entryDelimiter, range: bodyStart..<text.endIndex) else {
                break
            }

            entries.append(String(text[start.lowerBound..<end.upperBound]).trimmingCharacters(in: .whitespacesAndNewlines))
            searchStart = end.upperBound
        }

        return entries
    }

    private static func purgeLogs(except date: Date) throws {
        let directory = try logDirectory()
        let keepName = logFileName(for: date)
        let contents = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        for url in contents where url.lastPathComponent.hasPrefix("call-log-") && url.lastPathComponent != keepName {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private static func logURL(for date: Date) throws -> URL {
        try logDirectory().appendingPathComponent(logFileName(for: date), isDirectory: false)
    }

    private static func logDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appendingPathComponent("CallLogs", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func logFileName(for date: Date) -> String {
        "call-log-\(dateFormatter.string(from: date)).txt"
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS ZZZZZ"
        return formatter
    }()
}
