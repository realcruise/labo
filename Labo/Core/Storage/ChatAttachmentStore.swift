import Foundation
import UIKit
import UniformTypeIdentifiers

enum ChatAttachmentStore {
    private static let imageDirectoryName = "ChatImages"
    private static let fileDirectoryName = "ChatFiles"
    private static let thumbnailSuffix = "-thumb"

    static func saveImageData(_ data: Data) throws -> String {
        let directory = try imageDirectory()
        let filename = "\(UUID().uuidString).jpg"
        let url = directory.appendingPathComponent(filename)
        let prepared = prepareImageData(data) ?? PreparedImageData(fullSizeData: data, thumbnailData: data)
        try prepared.fullSizeData.write(to: url, options: [.atomic])
        try prepared.thumbnailData.write(to: thumbnailFileURL(for: filename), options: [.atomic])
        return filename
    }

    static func saveFileData(_ data: Data, suggestedName: String) throws -> String {
        let directory = try fileDirectory()
        let filename = "\(UUID().uuidString)__\(sanitizedFilename(suggestedName))"
        let url = directory.appendingPathComponent(filename)
        try data.write(to: url, options: [.atomic])
        return "\(fileDirectoryName)/\(filename)"
    }

    static func fileURL(for path: String) -> URL {
        if path.hasPrefix("/") {
            return URL(fileURLWithPath: path)
        }

        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if path.hasPrefix("\(fileDirectoryName)/") {
            return documents.appendingPathComponent(path)
        }

        return documents.appendingPathComponent(imageDirectoryName).appendingPathComponent(path)
    }

    static func imageURL(for path: String) -> URL {
        fileURL(for: path)
    }

    static func thumbnailURL(for path: String) -> URL {
        let url = imageURL(for: path)
        let thumbnail = thumbnailFileURL(for: path)
        return FileManager.default.fileExists(atPath: thumbnail.path) ? thumbnail : url
    }

    static func prepareImageData(_ data: Data) -> PreparedImageData? {
        ImageProcessing.prepareJPEGData(data)
    }

    static func thumbnailImage(from data: Data) -> UIImage? {
        ImageProcessing.image(from: data)
    }

    static func displayName(for path: String) -> String {
        let filename = fileURL(for: path).lastPathComponent
        guard let separatorRange = filename.range(of: "__") else {
            return filename
        }

        let displayName = filename[separatorRange.upperBound...]
        return displayName.isEmpty ? filename : String(displayName)
    }

    static func imageDataURL(for path: String) -> String? {
        let url = imageURL(for: path)
        guard let data = try? Data(contentsOf: url), !data.isEmpty else {
            return nil
        }

        return "data:\(mimeType(for: data, url: url));base64,\(data.base64EncodedString())"
    }

    static func mimeType(for url: URL, data: Data? = nil) -> String {
        if let data {
            return mimeType(for: data, url: url)
        }

        if let type = UTType(filenameExtension: url.pathExtension),
           let mimeType = type.preferredMIMEType {
            return mimeType
        }

        return "application/octet-stream"
    }

    private static func imageDirectory() throws -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let directory = documents.appendingPathComponent(imageDirectoryName, isDirectory: true)

        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        return directory
    }

    private static func fileDirectory() throws -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let directory = documents.appendingPathComponent(fileDirectoryName, isDirectory: true)

        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        return directory
    }

    private static func thumbnailFileURL(for path: String) -> URL {
        let url = imageURL(for: path)
        let baseName = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
        return url.deletingLastPathComponent().appendingPathComponent("\(baseName)\(thumbnailSuffix).\(ext)")
    }

    private static func sanitizedFilename(_ filename: String) -> String {
        let fallback = filename.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "attachment" : filename
        let invalidCharacters = CharacterSet(charactersIn: "/\\:?%*|\"<>")
            .union(.newlines)
            .union(.controlCharacters)
        return fallback
            .components(separatedBy: invalidCharacters)
            .joined(separator: "-")
    }

    private static func mimeType(for data: Data, url: URL) -> String {
        if data.starts(with: [0xFF, 0xD8, 0xFF]) {
            return "image/jpeg"
        }
        if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
            return "image/png"
        }
        if data.starts(with: [0x47, 0x49, 0x46]) {
            return "image/gif"
        }
        if data.count >= 12,
           let brand = String(data: Data(data[8..<12]), encoding: .ascii),
           brand == "heic" || brand == "heix" || brand == "hevc" || brand == "hevx" {
            return "image/heic"
        }

        switch url.pathExtension.lowercased() {
        case "png":
            return "image/png"
        case "gif":
            return "image/gif"
        case "heic", "heif":
            return "image/heic"
        default:
            return "image/jpeg"
        }
    }
}
