import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

@main struct StudioIntelligence {
    static func main() async {
        func emit(_ obj: [String: Any]) {
            if let data = try? JSONSerialization.data(withJSONObject: obj), let text = String(data: data, encoding: .utf8) { print(text) }
        }
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            let model = SystemLanguageModel.default
            guard case .available = model.availability else {
                emit(["available": false, "reason": String(describing: model.availability)]); return
            }
            if CommandLine.arguments.contains("--status") { emit(["available": true, "reason": "On-device system language model available"]); return }
            do {
                let input = FileHandle.standardInput.readDataToEndOfFile()
                guard let prompt = String(data: input, encoding: .utf8) else { emit(["error": "Invalid UTF-8"]); return }
                let session = LanguageModelSession(model: model)
                let result = try await session.respond(to: prompt)
                emit(["available": true, "text": result.content])
            } catch { emit(["error": String(describing: error)]) }
            return
        }
        #endif
        emit(["available": false, "reason": "Requires macOS 26+ and Foundation Models SDK"])
    }
}
