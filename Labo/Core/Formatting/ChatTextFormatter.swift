import Foundation

enum ChatTextFormatter {
    static func normalizeAssistantText(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .compactMap(normalizeAssistantLine)
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func normalizeAssistantLine(_ rawLine: Substring) -> String? {
        let line = String(rawLine)
        let trimmed = line.trimmingCharacters(in: .whitespaces)

        if trimmed == "---" {
            return nil
        }

        if let heading = firstMatch(
            in: line,
            pattern: #"^\s{0,3}#{1,6}\s+(.+)$"#
        ) {
            return heading.trimmingCharacters(in: .whitespaces)
        }

        if let unorderedItem = firstMatch(
            in: line,
            pattern: #"^\s{0,3}[*-]\s+(.+)$"#
        ) {
            return "• \(unorderedItem.trimmingCharacters(in: .whitespaces))"
        }

        return line
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let nsText = text as NSString
        let fullRange = NSRange(location: 0, length: nsText.length)
        guard let match = regex.firstMatch(in: text, range: fullRange),
              match.numberOfRanges > 1 else {
            return nil
        }
        return nsText.substring(with: match.range(at: 1))
    }
}

func normalizeAssistantText(_ text: String) -> String {
    ChatTextFormatter.normalizeAssistantText(text)
}
