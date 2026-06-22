import SwiftUI
import WebKit

struct ChatReferenceWebItem: Identifiable, Equatable {
    let reference: ChatReferenceLink

    var id: String {
        reference.id
    }
}

struct ChatReferenceLink: Identifiable, Equatable {
    let title: String
    let url: URL

    var id: String {
        url.absoluteString
    }

    var host: String {
        url.host(percentEncoded: false) ?? url.host ?? url.absoluteString
    }
}

struct ChatReferenceWebView: View {
    @Environment(\.dismiss) private var dismiss

    let item: ChatReferenceWebItem

    var body: some View {
        NavigationStack {
            WebPageView(url: item.reference.url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(item.reference.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("关闭") {
                            dismiss()
                        }
                    }
                }
        }
    }
}

struct WebPageView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard webView.url != url else { return }
        webView.load(URLRequest(url: url))
    }
}

struct ChatReferenceList: View {
    let references: [ChatReferenceLink]
    let onOpen: (ChatReferenceLink) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 6) {
                Text("参考 \(references.count) 篇资料")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color(hex: 0x6B6B6B))

                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x777777))
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(references.enumerated()), id: \.element.id) { index, reference in
                    Button {
                        onOpen(reference)
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1).")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color(hex: 0x2F6FB7))
                                .frame(width: 24, alignment: .leading)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(reference.title)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Color(hex: 0x2F6FB7))
                                    .lineLimit(1)

                                Text(reference.host)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(hex: 0x8A8A8A))
                                    .lineLimit(1)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum ChatReferenceExtractor {
    static func references(from content: String) -> [ChatReferenceLink] {
        var results: [ChatReferenceLink] = []
        var seen = Set<String>()

        for match in markdownLinkMatches(in: content) {
            append(title: match.title, urlString: match.urlString, to: &results, seen: &seen)
        }

        for urlString in bareURLMatches(in: content) {
            append(title: "", urlString: urlString, to: &results, seen: &seen)
        }

        return results
    }

    static func contentWithoutReferenceOnlyLines(_ content: String, references: [ChatReferenceLink]) -> String {
        guard !references.isEmpty else { return content }
        let referenceURLs = Set(references.map { $0.url.absoluteString })

        return content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
            .filter { line in
                !isReferenceOnlyLine(line, referenceURLs: referenceURLs)
            }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func append(
        title: String,
        urlString: String,
        to results: inout [ChatReferenceLink],
        seen: inout Set<String>
    ) {
        guard let url = normalizedURL(from: urlString) else { return }
        let key = url.absoluteString
        guard !seen.contains(key) else { return }
        seen.insert(key)

        let cleanedTitle = title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"'“”‘’"))
        results.append(ChatReferenceLink(
            title: cleanedTitle.isEmpty ? fallbackTitle(for: url) : cleanedTitle,
            url: url
        ))
    }

    private static func markdownLinkMatches(in content: String) -> [(title: String, urlString: String)] {
        let pattern = #"\[([^\]\n]+)\]\((https?://[^\s\)]+)\)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsContent = content as NSString
        return regex.matches(in: content, range: NSRange(location: 0, length: nsContent.length)).compactMap { match in
            guard match.numberOfRanges >= 3 else { return nil }
            return (
                nsContent.substring(with: match.range(at: 1)),
                nsContent.substring(with: match.range(at: 2))
            )
        }
    }

    private static func bareURLMatches(in content: String) -> [String] {
        let pattern = #"https?://[^\s\]\)>"'，。；、]+(?:[^\s\]\)>"'，。；、.,;:!?])?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsContent = content as NSString
        return regex.matches(in: content, range: NSRange(location: 0, length: nsContent.length)).map {
            nsContent.substring(with: $0.range)
        }
    }

    private static func isReferenceOnlyLine(_ line: String, referenceURLs: Set<String>) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard let urlString = bareURLMatches(in: trimmed).first,
              let url = normalizedURL(from: urlString),
              referenceURLs.contains(url.absoluteString) else {
            return false
        }

        let withoutMarkdownLinks = trimmed.replacingOccurrences(
            of: #"\[([^\]\n]+)\]\((https?://[^\s\)]+)\)"#,
            with: "",
            options: .regularExpression
        )
        let withoutURL = withoutMarkdownLinks.replacingOccurrences(of: urlString, with: "")
        let residue = withoutURL.trimmingCharacters(in: CharacterSet(charactersIn: " \t-_*#0123456789.、)）:：[]【】"))
        return residue.isEmpty
    }

    private static func normalizedURL(from urlString: String) -> URL? {
        let trimmed = urlString.trimmingCharacters(in: CharacterSet(charactersIn: " \n\t\r.,;:!?，。；：！？）)】]"))
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }

    private static func fallbackTitle(for url: URL) -> String {
        let pathTitle = url.deletingPathExtension().lastPathComponent
        if !pathTitle.isEmpty, pathTitle != "/" {
            return pathTitle.removingPercentEncoding ?? pathTitle
        }
        return url.host(percentEncoded: false) ?? url.host ?? url.absoluteString
    }
}
