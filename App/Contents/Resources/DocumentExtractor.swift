import Foundation
import PDFKit
import Vision
import ImageIO
import AppKit

enum ExtractionFailure: Error, LocalizedError {
    case usage, open(String), pageLimit, empty
    var errorDescription: String? {
        switch self {
        case .usage: return "Expected --pdf or --tiff followed by a file path."
        case .open(let name): return "Could not open \(name)."
        case .pageLimit: return "This document has more than 500 pages or images. Split it into smaller files and retry."
        case .empty: return "No readable text was found. Scanned PDFs and TIFF images are processed with on-device OCR."
        }
    }
}

func recognize(_ image: CGImage) throws -> String {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    let handler = VNImageRequestHandler(cgImage: image, options: [:])
    try handler.perform([request])
    return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
}

func pageImage(_ page: PDFPage) -> CGImage? {
    let bounds = page.bounds(for: .mediaBox)
    guard bounds.width > 0, bounds.height > 0 else { return nil }
    let scale = min(1.5, 3000 / max(bounds.width, bounds.height))
    let size = CGSize(width: max(1, bounds.width * scale), height: max(1, bounds.height * scale))
    return page.thumbnail(of: size, for: .mediaBox).cgImage(forProposedRect: nil, context: nil, hints: nil)
}

func extractPDF(_ url: URL) throws -> String {
    guard let document = PDFDocument(url: url) else { throw ExtractionFailure.open(url.lastPathComponent) }
    guard document.pageCount <= 500 else { throw ExtractionFailure.pageLimit }
    var out: [String] = []
    for index in 0..<document.pageCount {
        guard let page = document.page(at: index) else { continue }
        var text = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if text.count < 12, let image = pageImage(page) { text = try recognize(image) }
        out.append("--- Page \(index + 1) ---\n\(text)")
    }
    let result = out.joined(separator: "\n\n")
    guard !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ExtractionFailure.empty }
    return result
}

func extractTIFF(_ url: URL) throws -> String {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { throw ExtractionFailure.open(url.lastPathComponent) }
    let count = CGImageSourceGetCount(source)
    guard count > 0 else { throw ExtractionFailure.open(url.lastPathComponent) }
    guard count <= 500 else { throw ExtractionFailure.pageLimit }
    var out: [String] = []
    for index in 0..<count {
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceThumbnailMaxPixelSize: 4096,
                                        kCGImageSourceCreateThumbnailWithTransform: true]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary) else { continue }
        out.append("--- Image \(index + 1) ---\n\(try recognize(image))")
    }
    let result = out.joined(separator: "\n\n")
    guard !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ExtractionFailure.empty }
    return result
}

@main struct DocumentExtractor {
    static func main() {
        do {
            guard CommandLine.arguments.count == 3 else { throw ExtractionFailure.usage }
            let mode = CommandLine.arguments[1]
            let url = URL(fileURLWithPath: CommandLine.arguments[2])
            let result: String
            if mode == "--pdf" { result = try extractPDF(url) }
            else if mode == "--tiff" { result = try extractTIFF(url) }
            else { throw ExtractionFailure.usage }
            FileHandle.standardOutput.write(Data(result.utf8))
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            FileHandle.standardError.write(Data((message + "\n").utf8))
            exit(EXIT_FAILURE)
        }
    }
}
