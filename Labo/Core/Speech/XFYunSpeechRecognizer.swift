import AVFoundation
import CryptoKit
import Foundation

struct XFYunSpeechConfiguration {
    var appId: String
    var apiKey: String
    var apiSecret: String
    var endpoint: URL
    var language: String
}

enum XFYunSpeechRecognizerError: LocalizedError {
    case missingConfiguration
    case microphoneDenied
    case invalidAudioFormat
    case invalidEndpoint
    case invalidServerResponse
    case validationTimeout
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "请先在设置里填写讯飞多语种语音识别的 AppID、APIKey 和 APISecret。"
        case .microphoneDenied:
            return "没有麦克风权限，请在系统设置中允许 Labo 使用麦克风。"
        case .invalidAudioFormat:
            return "无法初始化麦克风音频格式。"
        case .invalidEndpoint:
            return "讯飞多语种语音识别地址无效。"
        case .invalidServerResponse:
            return "讯飞多语种语音识别返回了无法解析的响应。"
        case .validationTimeout:
            return "讯飞多语种语音识别连接超时，请检查网络或服务开通状态。"
        case .serverError(let message):
            return message
        }
    }
}

enum XFYunSpeechValidator {
    static func validate(configuration: XFYunSpeechConfiguration) async throws {
        try XFYunSpeechProtocol.validateRequiredSettings(configuration)
        let url = try XFYunSpeechSigning.signedURL(configuration: configuration)
        CallLogStore.append(
            title: "XFYun Speech Validation WebSocket Open",
            body: "URL: \(url.absoluteString)"
        )
        let task = URLSession.shared.webSocketTask(with: url)
        task.resume()
        defer { task.cancel(with: .goingAway, reason: nil) }

        let silence = Data(repeating: 0, count: 1_280)
        let firstFrame = try XFYunSpeechProtocol.frame(
            configuration: configuration,
            audio: silence,
            status: 0,
            sequence: 1
        )
        CallLogStore.append(
            title: "XFYun Speech Validation WebSocket Send",
            body: firstFrame
        )
        try await task.send(.string(firstFrame))

        let finalFrame = try XFYunSpeechProtocol.frame(
            configuration: configuration,
            audio: Data(),
            status: 2,
            sequence: 2
        )
        CallLogStore.append(
            title: "XFYun Speech Validation WebSocket Send",
            body: finalFrame
        )
        try await task.send(.string(finalFrame))

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                let message = try await task.receive()
                CallLogStore.append(
                    title: "XFYun Speech Validation WebSocket Receive",
                    body: CallLogStore.webSocketMessageDump(message)
                )
                let data: Data
                switch message {
                case .string(let text):
                    data = Data(text.utf8)
                case .data(let payload):
                    data = payload
                @unknown default:
                    throw XFYunSpeechRecognizerError.invalidServerResponse
                }
                let object = try XFYunSpeechProtocol.responseObject(from: data)
                try XFYunSpeechProtocol.validateResponseHeader(object)
            }
            group.addTask {
                try await Task.sleep(nanoseconds: 8_000_000_000)
                throw XFYunSpeechRecognizerError.validationTimeout
            }
            try await group.next()
            group.cancelAll()
        }
    }
}

struct SpeechRecognitionUpdate {
    var text: String
    var isFinal: Bool
}

final class XFYunSpeechRecognizer {
    var onUpdate: ((SpeechRecognitionUpdate) -> Void)?
    var onError: ((Error) -> Void)?
    var onFinish: ((String) -> Void)?

    private let sampleRate = 16_000
    private let chunkByteCount = 1_280
    private let audioQueue = DispatchQueue(label: "labo.xfyun.speech.audio")

    private var configuration: XFYunSpeechConfiguration?
    private var audioEngine: AVAudioEngine?
    private var converter: AVAudioConverter?
    private var webSocketTask: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var sendTask: Task<Void, Never>?
    private var pendingAudio = Data()
    private var latestSegments: [Int: String] = [:]
    private var lastText = ""
    private var sequence = 0
    private var isStopping = false

    func start(configuration: XFYunSpeechConfiguration) async throws {
        try XFYunSpeechProtocol.validateRequiredSettings(configuration)
        guard await requestMicrophonePermission() else {
            throw XFYunSpeechRecognizerError.microphoneDenied
        }

        cancel()
        self.configuration = configuration
        isStopping = false
        pendingAudio.removeAll(keepingCapacity: true)
        latestSegments.removeAll(keepingCapacity: true)
        lastText = ""
        sequence = 0

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
        try session.setPreferredSampleRate(Double(sampleRate))
        try session.setActive(true)

        let url = try XFYunSpeechSigning.signedURL(configuration: configuration)
        CallLogStore.append(
            title: "XFYun Speech WebSocket Open",
            body: "URL: \(url.absoluteString)"
        )
        let task = URLSession.shared.webSocketTask(with: url)
        webSocketTask = task
        task.resume()
        receiveTask = Task { [weak self] in await self?.receiveLoop() }
        try startAudio()
    }

    func stop() {
        guard !isStopping else { return }
        isStopping = true
        stopAudio()
        audioQueue.async { [weak self] in
            guard let self else { return }
            if !self.pendingAudio.isEmpty {
                self.sendAudio(self.pendingAudio, status: self.sequence == 0 ? 0 : 1)
                self.pendingAudio.removeAll(keepingCapacity: true)
            }
            if self.sequence == 0 {
                self.sendAudio(Data(), status: 0)
            }
            self.sendAudio(Data(), status: 2)
        }
    }

    func cancel() {
        isStopping = true
        stopAudio()
        receiveTask?.cancel()
        receiveTask = nil
        sendTask?.cancel()
        sendTask = nil
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        configuration = nil
        pendingAudio.removeAll(keepingCapacity: true)
    }

    private func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            if #available(iOS 17.0, *) {
                AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
            } else {
                AVAudioSession.sharedInstance().requestRecordPermission { continuation.resume(returning: $0) }
            }
        }
    }

    private func startAudio() throws {
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let inputFormat = input.outputFormat(forBus: 0)
        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: Double(sampleRate),
            channels: 1,
            interleaved: true
        ), let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else {
            throw XFYunSpeechRecognizerError.invalidAudioFormat
        }

        audioEngine = engine
        self.converter = converter
        input.installTap(onBus: 0, bufferSize: 1_024, format: inputFormat) { [weak self] buffer, _ in
            self?.handleAudioBuffer(buffer, inputFormat: inputFormat, outputFormat: outputFormat)
        }
        engine.prepare()
        try engine.start()
    }

    private func stopAudio() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        converter = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func handleAudioBuffer(_ buffer: AVAudioPCMBuffer, inputFormat: AVAudioFormat, outputFormat: AVAudioFormat) {
        guard let converter else { return }
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * outputFormat.sampleRate / inputFormat.sampleRate) + 16
        guard let converted = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return }

        var didProvideInput = false
        let status = converter.convert(to: converted, error: nil) { _, outStatus in
            if didProvideInput {
                outStatus.pointee = .noDataNow
                return nil
            }
            didProvideInput = true
            outStatus.pointee = .haveData
            return buffer
        }
        guard status != .error, converted.frameLength > 0, let channelData = converted.int16ChannelData else { return }
        let data = Data(bytes: channelData[0], count: Int(converted.frameLength) * MemoryLayout<Int16>.size)
        audioQueue.async { [weak self] in self?.appendAudio(data) }
    }

    private func appendAudio(_ data: Data) {
        guard !isStopping else { return }
        pendingAudio.append(data)
        while pendingAudio.count >= chunkByteCount {
            let chunk = Data(pendingAudio.prefix(chunkByteCount))
            pendingAudio.removeFirst(chunkByteCount)
            sendAudio(chunk, status: sequence == 0 ? 0 : 1)
        }
    }

    private func sendAudio(_ data: Data, status: Int) {
        guard let configuration else { return }
        sequence += 1
        do {
            let text = try XFYunSpeechProtocol.frame(
                configuration: configuration,
                audio: data,
                status: status,
                sequence: sequence
            )
            CallLogStore.append(
                title: "XFYun Speech WebSocket Send",
                body: text
            )
            let previousTask = sendTask
            sendTask = Task { [weak self] in
                await previousTask?.value
                guard !Task.isCancelled else { return }
                do {
                    try await self?.webSocketTask?.send(.string(text))
                } catch {
                    self?.reportError(error)
                }
            }
        } catch {
            reportError(error)
        }
    }

    private func receiveLoop() async {
        while !Task.isCancelled {
            do {
                guard let webSocketTask else { return }
                let message = try await webSocketTask.receive()
                CallLogStore.append(
                    title: "XFYun Speech WebSocket Receive",
                    body: CallLogStore.webSocketMessageDump(message)
                )
                switch message {
                case .data(let data):
                    try handleServerPayload(data)
                case .string(let text):
                    try handleServerPayload(Data(text.utf8))
                @unknown default:
                    throw XFYunSpeechRecognizerError.invalidServerResponse
                }
            } catch {
                if isStopping {
                    onFinish?(lastText)
                } else {
                    reportError(error)
                }
                return
            }
        }
    }

    private func handleServerPayload(_ data: Data) throws {
        let object = try XFYunSpeechProtocol.responseObject(from: data)
        try XFYunSpeechProtocol.validateResponseHeader(object)

        let header = object["header"] as? [String: Any]
        let headerStatus = header?["status"] as? Int
        if let result = (object["payload"] as? [String: Any])?["result"] as? [String: Any],
           let encodedText = result["text"] as? String,
           let textData = Data(base64Encoded: encodedText),
           let decoded = try JSONSerialization.jsonObject(with: textData) as? [String: Any] {
            let segmentId = decoded["sn"] as? Int ?? latestSegments.count
            let segmentText = XFYunSpeechProtocol.transcript(from: decoded)
            if !segmentText.isEmpty {
                latestSegments[segmentId] = segmentText
                lastText = latestSegments.keys.sorted().compactMap { latestSegments[$0] }.joined()
                let isFinal = decoded["ls"] as? Bool == true || headerStatus == 2
                onUpdate?(SpeechRecognitionUpdate(text: lastText, isFinal: isFinal))
            }
        }

        if headerStatus == 2 {
            onFinish?(lastText)
            cancel()
        }
    }

    private func reportError(_ error: Error) {
        cancel()
        onError?(error)
    }
}

private enum XFYunSpeechProtocol {
    static func validateRequiredSettings(_ configuration: XFYunSpeechConfiguration) throws {
        guard !configuration.appId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !configuration.apiSecret.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw XFYunSpeechRecognizerError.missingConfiguration
        }
    }

    static func frame(
        configuration: XFYunSpeechConfiguration,
        audio: Data,
        status: Int,
        sequence: Int
    ) throws -> String {
        var root: [String: Any] = [
            "header": [
                "app_id": configuration.appId.trimmingCharacters(in: .whitespacesAndNewlines),
                "status": status
            ],
            "payload": [
                "audio": [
                    "encoding": "raw",
                    "sample_rate": 16_000,
                    "channels": 1,
                    "bit_depth": 16,
                    "seq": sequence,
                    "status": status,
                    "audio": audio.base64EncodedString()
                ]
            ]
        ]

        if status == 0 {
            var iat: [String: Any] = [
                "domain": "slm",
                "language": "mul_cn",
                "accent": "mandarin",
                "eos": 6_000,
                "result": [
                    "encoding": "utf8",
                    "compress": "raw",
                    "format": "json"
                ]
            ]
            let language = configuration.language.trimmingCharacters(in: .whitespacesAndNewlines)
            if !language.isEmpty {
                iat["ln"] = language
            }
            root["parameter"] = ["iat": iat]
        }

        let data = try JSONSerialization.data(withJSONObject: root)
        guard let text = String(data: data, encoding: .utf8) else {
            throw XFYunSpeechRecognizerError.invalidServerResponse
        }
        return text
    }

    static func responseObject(from data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw XFYunSpeechRecognizerError.invalidServerResponse
        }
        return object
    }

    static func validateResponseHeader(_ object: [String: Any]) throws {
        guard let header = object["header"] as? [String: Any] else {
            throw XFYunSpeechRecognizerError.invalidServerResponse
        }
        let code = (header["code"] as? Int) ?? Int(header["code"] as? String ?? "")
        guard code == 0 else {
            let message = header["message"] as? String ?? "错误码：\(code ?? -1)"
            throw XFYunSpeechRecognizerError.serverError("讯飞多语种语音识别失败：\(message)")
        }
    }

    static func transcript(from decoded: [String: Any]) -> String {
        guard let words = decoded["ws"] as? [[String: Any]] else { return "" }
        return words.compactMap { word in
            guard let candidates = word["cw"] as? [[String: Any]] else { return nil }
            return candidates.first?["w"] as? String
        }.joined()
    }
}

private enum XFYunSpeechSigning {
    static func signedURL(configuration: XFYunSpeechConfiguration) throws -> URL {
        guard let host = configuration.endpoint.host, !host.isEmpty,
              var components = URLComponents(url: configuration.endpoint, resolvingAgainstBaseURL: false) else {
            throw XFYunSpeechRecognizerError.invalidEndpoint
        }

        let date = XFYunDateFormatters.rfc1123.string(from: Date())
        let requestLine = "GET \(components.percentEncodedPath.isEmpty ? "/" : components.percentEncodedPath) HTTP/1.1"
        let signatureOrigin = "host: \(host)\ndate: \(date)\n\(requestLine)"
        let key = SymmetricKey(data: Data(configuration.apiSecret.trimmingCharacters(in: .whitespacesAndNewlines).utf8))
        let signature = Data(HMAC<SHA256>.authenticationCode(for: Data(signatureOrigin.utf8), using: key))
            .base64EncodedString()
        let authorizationOrigin = """
        api_key="\(configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines))", algorithm="hmac-sha256", headers="host date request-line", signature="\(signature)"
        """
        components.queryItems = [
            URLQueryItem(name: "authorization", value: Data(authorizationOrigin.utf8).base64EncodedString()),
            URLQueryItem(name: "date", value: date),
            URLQueryItem(name: "host", value: host)
        ]
        guard let url = components.url else {
            throw XFYunSpeechRecognizerError.invalidEndpoint
        }
        return url
    }
}

private enum XFYunDateFormatters {
    static let rfc1123: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
        return formatter
    }()
}
