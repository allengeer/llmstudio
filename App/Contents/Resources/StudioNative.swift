import SwiftUI
import AppKit
import Foundation
import Darwin
import UniformTypeIdentifiers
import WebKit

typealias JSON = [String: Any]
enum StudioAppearance: String, CaseIterable {
    case forest, moon
    var title: String { self == .forest ? "Forest Earth" : "Moonlit Blue" }
    var shortTitle: String { self == .forest ? "Forest" : "Moon" }
}
struct StudioAppearanceIcon: View {
    let appearance: StudioAppearance
    let color: Color
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            if appearance == .forest {
                var tree = Path()
                tree.move(to: CGPoint(x: w * 0.5, y: h * 0.06))
                tree.addLine(to: CGPoint(x: w * 0.225, y: h * 0.46))
                tree.addLine(to: CGPoint(x: w * 0.355, y: h * 0.46))
                tree.addLine(to: CGPoint(x: w * 0.225, y: h * 0.64))
                tree.addLine(to: CGPoint(x: w * 0.43, y: h * 0.64))
                tree.addLine(to: CGPoint(x: w * 0.43, y: h * 0.91))
                tree.addLine(to: CGPoint(x: w * 0.57, y: h * 0.91))
                tree.addLine(to: CGPoint(x: w * 0.57, y: h * 0.64))
                tree.addLine(to: CGPoint(x: w * 0.775, y: h * 0.64))
                tree.addLine(to: CGPoint(x: w * 0.645, y: h * 0.46))
                tree.addLine(to: CGPoint(x: w * 0.775, y: h * 0.46))
                tree.closeSubpath()
                tree.move(to: CGPoint(x: w * 0.5, y: h * 0.09))
                tree.addLine(to: CGPoint(x: w * 0.5, y: h * 0.86))
                context.stroke(tree, with: .color(color), style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
            } else {
                var crescent = Path()
                crescent.addEllipse(in: CGRect(x: w * 0.08, y: h * 0.10, width: w * 0.72, height: h * 0.78))
                crescent.addEllipse(in: CGRect(x: w * 0.35, y: h * 0.01, width: w * 0.70, height: h * 0.72))
                context.fill(crescent, with: .color(color), style: FillStyle(eoFill: true))
                var star = Path()
                star.move(to: CGPoint(x: w * 0.80, y: h * 0.11)); star.addLine(to: CGPoint(x: w * 0.80, y: h * 0.39))
                star.move(to: CGPoint(x: w * 0.66, y: h * 0.25)); star.addLine(to: CGPoint(x: w * 0.94, y: h * 0.25))
                context.stroke(star, with: .color(color), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }.frame(width: 14, height: 14)
    }
}
enum StudioMode: String, CaseIterable, Identifiable {
    case chat, coding, agent
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbolName: String { self == .chat ? "text.bubble" : self == .coding ? "chevron.left.forwardslash.chevron.right" : "sparkles" }
}
enum StudioPalette {
    static var appearance: StudioAppearance { StudioAppearance(rawValue: UserDefaults.standard.string(forKey: "studioAppearance") ?? "forest") ?? .forest }
    static var canvas: Color { appearance == .forest ? Color(red: 0.205, green: 0.275, blue: 0.195) : Color(red: 0.175, green: 0.255, blue: 0.365) }
    static var panel: Color { appearance == .forest ? Color(red: 0.295, green: 0.380, blue: 0.265) : Color(red: 0.245, green: 0.345, blue: 0.475) }
    static var panelRaised: Color { appearance == .forest ? Color(red: 0.375, green: 0.465, blue: 0.330) : Color(red: 0.325, green: 0.430, blue: 0.580) }
    static var panelLine: Color { appearance == .forest ? Color(red: 0.535, green: 0.610, blue: 0.455) : Color(red: 0.470, green: 0.580, blue: 0.700) }
    static var ink: Color { appearance == .forest ? Color(red: 0.920, green: 0.920, blue: 0.855) : Color(red: 0.900, green: 0.940, blue: 0.985) }
    static var muted: Color { appearance == .forest ? Color(red: 0.755, green: 0.790, blue: 0.700) : Color(red: 0.720, green: 0.790, blue: 0.875) }
    static var cyan: Color { appearance == .forest ? Color(red: 0.645, green: 0.855, blue: 0.865) : Color(red: 0.565, green: 0.915, blue: 0.975) }
    static var mint: Color { appearance == .forest ? Color(red: 0.775, green: 0.855, blue: 0.610) : Color(red: 0.600, green: 0.925, blue: 0.855) }
    static var violet: Color { appearance == .forest ? Color(red: 0.705, green: 0.745, blue: 0.535) : Color(red: 0.665, green: 0.655, blue: 0.875) }
    static let leather = Color(red: 0.945, green: 0.930, blue: 0.885)
    static let leatherRaised = Color(red: 0.975, green: 0.964, blue: 0.928)
    static let leatherLine = Color(red: 0.800, green: 0.785, blue: 0.735)
    static let leatherInk = Color(red: 0.145, green: 0.165, blue: 0.150)
    static let leatherMuted = Color(red: 0.365, green: 0.395, blue: 0.365)
    static var leatherAccent: Color { appearance == .forest ? Color(red: 0.255, green: 0.405, blue: 0.315) : Color(red: 0.245, green: 0.415, blue: 0.555) }
    static var editorBackground: NSColor { appearance == .forest ? NSColor(calibratedRed:0.945,green:0.930,blue:0.885,alpha:1) : NSColor(calibratedRed:0.945,green:0.930,blue:0.885,alpha:1) }
    static var editorText: NSColor { NSColor(calibratedRed:0.145,green:0.165,blue:0.150,alpha:1) }
    static var editorCaret: NSColor { appearance == .forest ? NSColor(calibratedRed:0.255,green:0.405,blue:0.315,alpha:1) : NSColor(calibratedRed:0.245,green:0.415,blue:0.555,alpha:1) }
}
struct StudioError: LocalizedError { let message: String; var errorDescription: String? { message } }
struct Model: Identifiable, Codable { let id: String; let name: String; let path: String; let kind: String; let bytes: Int64 }
struct LibraryItem: Identifiable, Codable { let id: String; let name: String; let group: String; let runtime: String; let state: String; let path: String; let bytes: Int64; let files: Int; let expected: Int?; let present: Int; let repo: String }
struct Entry: Identifiable, Codable { let name: String; let path: String; let dir: Bool; var id: String { path } }
struct Page: Codable { let content: String; let offset: Int64; let end: Int64; let size: Int64; let version: String }
struct Message: Identifiable, Codable { var id = UUID(); let role: String; var content: String
    enum CodingKeys: String, CodingKey { case role, content }
}
struct RecentConversation: Identifiable, Codable { let id: String; let mode: String; let updated: Double; let state: String; let title: String; let preview: String }
struct SourceAttachment: Identifiable, Codable { let id: String; let name: String; let size: Int64; let sha256: String; let complete: Bool; let mime: String }
struct PersistentFolderBookmark: Identifiable, Codable, Equatable { var path: String; var data: Data; var id: String { path } }
func decode<T: Decodable>(_ value: Any, as type: T.Type) throws -> T {
    try JSONDecoder().decode(type, from: JSONSerialization.data(withJSONObject: value))
}
func pretty(_ value: Any) -> String {
    guard JSONSerialization.isValidJSONObject(value), let d = try? JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted,.sortedKeys]) else { return String(describing: value) }
    return String(decoding: d, as: UTF8.self)
}
func byteLabel(_ n: Int64) -> String { ByteCountFormatter.string(fromByteCount: n, countStyle: .file) }

struct MarkdownPart: Identifiable {
    let id = UUID()
    let text: String
    let isCode: Bool
    let language: String
    var data: ResponseDataSet? = nil
    var headingLevel: Int? = nil
}

struct ResponseDataSet: Identifiable {
    let id = UUID()
    let title: String
    let headers: [String]
    let rows: [[String]]

    var numericColumns: [Int] {
        headers.indices.filter { column in
            let values = rows.compactMap { $0.indices.contains(column) ? Self.number($0[column]) : nil }
            return !values.isEmpty && values.count * 2 >= max(1, rows.count)
        }
    }

    static func number(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "").replacingOccurrences(of: "%", with: ""))
    }
}

enum ResponsePresentationModel {
static func parts(from source: String) -> [MarkdownPart] {
    guard let regex = try? NSRegularExpression(pattern: "(?s)```([^\\n`]*)\\n(.*?)```") else {
        return [MarkdownPart(text: source, isCode: false, language: "")]
    }
    let ns = source as NSString
    let matches = regex.matches(in: source, range: NSRange(location: 0, length: ns.length))
    guard !matches.isEmpty else { return proseParts(source) }
    var parts: [MarkdownPart] = []
    var cursor = 0
    for match in matches {
        if match.range.location > cursor {
            parts.append(contentsOf: proseParts(ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))))
        }
        let code = ns.substring(with: match.range(at: 2))
        let language = ns.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let data = responseDataSet(code, language: language)
        parts.append(MarkdownPart(text: code, isCode: true, language: language, data: data))
        cursor = NSMaxRange(match.range)
    }
    if cursor < ns.length { parts.append(contentsOf: proseParts(ns.substring(from: cursor))) }
    return parts
}
}

private func proseParts(_ source: String) -> [MarkdownPart] {
    var normalized = source
        .replacingOccurrences(of: #"(?<=[.!?])(?=[A-Z])"#, with: " ", options: .regularExpression)
        .replacingOccurrences(of: #"(?<=[,:;])(?=[A-Z])"#, with: " ", options: .regularExpression)
        .replacingOccurrences(of: #"(?<=[a-z])(?=[A-Z][a-z])"#, with: " ", options: .regularExpression)
        .replacingOccurrences(of: #"(?m)(?<!\n)\s+(?=#{1,6}\s)"#, with: "\n\n", options: .regularExpression)
        .replacingOccurrences(of: #"(?=\*\*[^*\n]{1,60}:\*\*)"#, with: "\n\n", options: .regularExpression)
        .replacingOccurrences(of: #"(?<=[A-Za-z0-9.)])(?=(?:Goal|Top priorities|Priorities|Dependencies|Acceptance checks|Summary|Conclusion|Requirements|Approach|Findings|Risks|Next steps):\s)"#, with: "\n\n", options: .regularExpression)
        .replacingOccurrences(of: #"\s+(?=\d+[.)]\s|[-*+]\s|>\s)"#, with: "\n", options: .regularExpression)
    for label in ["Goal", "Top priorities", "Priorities", "Dependencies", "Acceptance checks", "Summary", "Conclusion", "Requirements", "Approach", "Findings", "Risks", "Next steps"] {
        let boldLabel = "**\(label):**"
        if normalized.contains(boldLabel) {
            normalized = normalized.replacingOccurrences(of: boldLabel, with: "\n\n\(boldLabel)")
        } else {
            normalized = normalized.replacingOccurrences(of: "\(label):", with: "\n\n**\(label):**")
        }
    }
    normalized = normalizeInlineEmphasisSpacing(normalized)
    return normalized.components(separatedBy: "\n\n").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }.map { block in
            if let table = markdownTable(block) { return MarkdownPart(text: block, isCode: false, language: "", data: table) }
            if let match = block.range(of: #"^\s*(#{1,6})\s+(.+?)\s*#*\s*$"#, options: .regularExpression) {
                let heading = String(block[match])
                let level = heading.prefix(while: { $0 == "#" }).count
                let title = heading.dropFirst(level).trimmingCharacters(in: CharacterSet(charactersIn: " #\t"))
                return MarkdownPart(text: title, isCode: false, language: "", headingLevel: level)
            }
            return MarkdownPart(text: block, isCode: false, language: "")
        }
}

private func normalizeInlineEmphasisSpacing(_ source: String) -> String {
    guard let regex = try? NSRegularExpression(pattern: #"\*\*[^*\n]+\*\*"#) else { return source }
    let original = source as NSString
    let matches = regex.matches(in: source, range: NSRange(location: 0, length: original.length))
    let output = NSMutableString(string: source)
    for match in matches.reversed() {
        let start = match.range.location
        let end = NSMaxRange(match.range)
        let before = start > 0 ? original.character(at: start - 1) : 0
        let after = end < original.length ? original.character(at: end) : 0
        let needsLeadingSpace = start > 0 && (isAlphaNumericCodeUnit(before) || before == 44 || before == 58 || before == 59)
        let needsTrailingSpace = end < original.length && (isAlphaNumericCodeUnit(after) || after == 8212 || after == 8211)
        if needsLeadingSpace { output.insert(" ", at: start) }
        if needsTrailingSpace { output.insert(" ", at: end + (needsLeadingSpace ? 1 : 0)) }
    }
    return output as String
}

private func isAlphaNumericCodeUnit(_ value: unichar) -> Bool {
    guard let scalar = UnicodeScalar(value) else { return false }
    return CharacterSet.alphanumerics.contains(scalar)
}

private func responseDataSet(_ source: String, language: String) -> ResponseDataSet? {
    if ["csv", "tsv"].contains(language) {
        let delimiter: Character = language == "tsv" ? "\t" : ","
        let rows = source.split(whereSeparator: \.isNewline).map { parseDelimitedRow(String($0), delimiter: delimiter) }
        guard let headers = rows.first, headers.count > 1, rows.count > 1 else { return nil }
        return ResponseDataSet(title: "Data", headers: Array(headers), rows: Array(rows.dropFirst().prefix(200)).map { Array($0.prefix(headers.count)) })
    }
    guard language == "json", let encoded = source.data(using: .utf8),
          let values = try? JSONSerialization.jsonObject(with: encoded) as? [[String: Any]],
          let first = values.first else { return nil }
    let headers = first.keys.sorted()
    guard !headers.isEmpty, values.count > 0 else { return nil }
    let rows = values.prefix(200).map { object in headers.map { dataCell(object[$0]) } }
    return ResponseDataSet(title: "Data", headers: headers, rows: rows)
}

private func parseDelimitedRow(_ line: String, delimiter: Character) -> [String] {
    let characters = Array(line)
    var cells: [String] = []
    var cell = ""
    var quoted = false
    var index = 0
    while index < characters.count {
        let character = characters[index]
        if character == "\"" {
            if quoted && index + 1 < characters.count && characters[index + 1] == "\"" {
                cell.append("\""); index += 1
            } else {
                quoted.toggle()
            }
        } else if character == delimiter && !quoted {
            cells.append(cell.trimmingCharacters(in: .whitespacesAndNewlines)); cell = ""
        } else {
            cell.append(character)
        }
        index += 1
    }
    cells.append(cell.trimmingCharacters(in: .whitespacesAndNewlines))
    return cells
}

private func markdownTable(_ source: String) -> ResponseDataSet? {
    let lines = source.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }
    guard lines.count >= 3 else { return nil }
    func cells(_ line: String) -> [String] {
        var value = line
        if value.hasPrefix("|") { value.removeFirst() }
        if value.hasSuffix("|") { value.removeLast() }
        return value.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
    let headers = cells(lines[0])
    let rule = cells(lines[1])
    guard headers.count > 1, rule.count == headers.count,
          rule.allSatisfy({ $0.range(of: #"^:?-{3,}:?$"#, options: .regularExpression) != nil }) else { return nil }
    let rows = lines.dropFirst(2).prefix(200).map { Array(cells($0).prefix(headers.count)) }
    return ResponseDataSet(title: "Data", headers: headers, rows: rows)
}

private func dataCell(_ value: Any?) -> String {
    guard let value else { return "" }
    if value is NSNull { return "—" }
    if let string = value as? String { return string }
    if let number = value as? NSNumber { return number.stringValue }
    if JSONSerialization.isValidJSONObject(value), let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]), let text = String(data: data, encoding: .utf8) { return text }
    return String(describing: value)
}

func presentedMessageText(_ content: String, role: String) -> String {
    var value = content.replacingOccurrences(of: #"(?s)\s*Attached source artifacts available to the local model:.*$"#, with: "", options: .regularExpression)
    if role == "assistant" {
        value = value.replacingOccurrences(of: #"(?is)\s*Single window covers .*?no further context needed\.?"#, with: "", options: .regularExpression)
        value = value.replacingOccurrences(of: #"(?is)\s*Coverage ledger verified complete:.*$"#, with: "", options: .regularExpression)
        value = value.components(separatedBy: .newlines).filter { line in
            !line.trimmingCharacters(in: .whitespaces).hasPrefix("Coverage ledger verified complete:") &&
            line.range(of: #"(?i)^\s*single window covers .*no further context needed\.?\s*$"#, options: .regularExpression) == nil
        }.joined(separator: "\n")
    }
    return value.trimmingCharacters(in: .whitespacesAndNewlines)
}

func copyToClipboard(_ text: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
}

struct MarkdownMessageView: View {
    let content: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(ResponsePresentationModel.parts(from: content)) { part in
                if let data = part.data {
                    ResponseDataWidget(data: data, source: part.isCode ? part.text : nil, language: part.language)
                        .padding(.vertical, 3)
                } else if part.isCode {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(part.language.isEmpty ? "Code" : part.language).font(.caption2).foregroundStyle(.secondary)
                            Spacer()
                            Button { copyToClipboard(part.text) } label: { Image(systemName: "doc.on.doc") }
                                .buttonStyle(.plain).help("Copy code block")
                        }
                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(part.text).font(.custom("FiraCode-Regular", size: 12, relativeTo: .caption)).textSelection(.enabled)
                        }
                    }.padding(11).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                } else if let level = part.headingLevel {
                    Text(part.text)
                        .font(.system(size: max(14, 23 - Double(level) * 1.5), weight: level < 3 ? .bold : .semibold))
                        .foregroundStyle(StudioPalette.leatherInk)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, level < 3 ? 9 : 5)
                        .padding(.bottom, 1)
                } else if !part.text.isEmpty {
                    if let parsed = try? AttributedString(markdown: part.text, options: .init(interpretedSyntax: .full)) {
                        Text(parsed).lineSpacing(4).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Text(part.text).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ResponseDataWidget: View {
    enum Mode: String { case table = "Table", chart = "Chart", source = "Source" }
    let data: ResponseDataSet
    let source: String?
    let language: String
    @State private var mode: Mode = .table
    @State private var sortColumn: Int?
    @State private var ascending = true
    @State private var selectedMetric = 0

    private var rows: [[String]] {
        guard let sortColumn else { return data.rows }
        return data.rows.sorted { lhs, rhs in
            let a = lhs.indices.contains(sortColumn) ? lhs[sortColumn] : ""
            let b = rhs.indices.contains(sortColumn) ? rhs[sortColumn] : ""
            if let av = ResponseDataSet.number(a), let bv = ResponseDataSet.number(b) { return ascending ? av < bv : av > bv }
            return ascending ? a.localizedStandardCompare(b) == .orderedAscending : a.localizedStandardCompare(b) == .orderedDescending
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Label(data.title, systemImage: "chart.bar.xaxis").font(.caption.weight(.semibold)).foregroundStyle(StudioPalette.leatherInk)
                Text("\(data.rows.count) rows").font(.caption2).foregroundStyle(StudioPalette.leatherMuted)
                Spacer(minLength: 4)
                modeButton(.table)
                if !data.numericColumns.isEmpty { modeButton(.chart) }
                if source != nil { modeButton(.source) }
            }
            if mode == .table {
                dataTable
            } else if mode == .chart, !data.numericColumns.isEmpty {
                metricSelector
                ResponseBarChart(data: data, column: data.numericColumns[min(selectedMetric, data.numericColumns.count - 1)])
            } else if let source {
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(source).font(.custom("FiraCode-Regular", size: 11, relativeTo: .caption)).textSelection(.enabled)
                }.frame(maxHeight: 220, alignment: .topLeading)
            }
        }
        .padding(11)
        .background(StudioPalette.leatherRaised.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(StudioPalette.leatherLine.opacity(0.65), lineWidth: 1))
    }

    private var dataTable: some View {
        ScrollView([.horizontal, .vertical], showsIndicators: true) {
            VStack(alignment: .leading, spacing: 0) {
                tableRow(data.headers, index: -1)
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in tableRow(row, index: index) }
            }
        }.frame(maxHeight: 250)
    }

    private func tableRow(_ values: [String], index: Int) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(data.headers.enumerated()), id: \.offset) { column, header in
                let value = values.indices.contains(column) ? values[column] : ""
                Group {
                    if index == -1 {
                        Button {
                            if sortColumn == column { ascending.toggle() } else { sortColumn = column; ascending = true }
                        } label: {
                            HStack(spacing: 4) {
                                Text(header).lineLimit(1)
                                if sortColumn == column { Image(systemName: ascending ? "chevron.up" : "chevron.down").font(.system(size: 8, weight: .bold)) }
                            }.font(.caption.weight(.semibold)).foregroundStyle(StudioPalette.leatherInk)
                        }.buttonStyle(.plain)
                    } else {
                        Text(value).font(.caption).foregroundStyle(StudioPalette.leatherInk).lineLimit(2).textSelection(.enabled)
                    }
                }
                .frame(width: column == 0 ? 142 : 112, alignment: .leading)
                .padding(.horizontal, 8).padding(.vertical, 7)
            }
        }
        .background(index == -1 ? StudioPalette.leatherLine.opacity(0.35) : (index.isMultiple(of: 2) ? Color.clear : StudioPalette.leather.opacity(0.28)))
        .overlay(alignment: .bottom) { Rectangle().fill(StudioPalette.leatherLine.opacity(0.38)).frame(height: 0.5) }
    }

    private var metricSelector: some View {
        HStack(spacing: 5) {
            ForEach(Array(data.numericColumns.enumerated()), id: \.offset) { index, column in
                Button(data.headers[column]) { selectedMetric = index }
                    .font(.caption2.weight(.semibold)).buttonStyle(.bordered)
                    .tint(selectedMetric == index ? StudioPalette.leatherAccent : StudioPalette.leatherMuted)
            }
        }
    }

    private func modeButton(_ value: Mode) -> some View {
        Button(value.rawValue) { mode = value }
            .font(.system(size: 9, weight: .semibold)).buttonStyle(.bordered)
            .tint(mode == value ? StudioPalette.leatherAccent : StudioPalette.leatherMuted)
            .controlSize(.small)
    }
}

private struct ResponseBarChart: View {
    let data: ResponseDataSet
    let column: Int

    private var points: [(label: String, value: Double)] {
        data.rows.compactMap { row in
            guard row.indices.contains(column), let value = ResponseDataSet.number(row[column]) else { return nil }
            return (row.first ?? "", value)
        }
    }

    var body: some View {
        let maximum = max(1, points.map { abs($0.value) }.max() ?? 1)
        ScrollView(.horizontal, showsIndicators: true) {
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(points.prefix(60).enumerated()), id: \.offset) { _, point in
                    VStack(spacing: 5) {
                        Text(point.value.formatted(.number.precision(.fractionLength(0...2))))
                            .font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(StudioPalette.leatherMuted).lineLimit(1)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(point.value < 0 ? Color.orange.opacity(0.8) : StudioPalette.leatherAccent)
                            .frame(width: 30, height: max(4, CGFloat(abs(point.value) / maximum) * 120))
                        Text(point.label).font(.caption2).foregroundStyle(StudioPalette.leatherInk).lineLimit(1).frame(width: 60)
                    }.frame(width: 64, height: 175, alignment: .bottom)
                }
            }.padding(.horizontal, 5)
        }.frame(height: 185)
    }
}

// Owns the private native-to-engine transport.
final class Engine {
    let process: Process
    let base: URL
    let token: String
    let session: URLSession
    init() throws {
        guard let resources = Bundle.main.resourceURL else { throw StudioError(message: "Missing app resources.") }
        let home = FileManager.default.homeDirectoryForCurrentUser
        let candidates = [ProcessInfo.processInfo.environment["STUDIO_PYTHON"] ?? "", resources.appendingPathComponent("python/bin/python3").path, home.appendingPathComponent("Library/Application Support/GPU Pipeline/python/bin/python3").path, "/opt/homebrew/bin/python3", "/usr/local/bin/python3", "/usr/bin/python3"]
        let python = candidates.first { path in
            guard FileManager.default.isExecutableFile(atPath: path) else { return false }
            let test = Process(); test.executableURL = URL(fileURLWithPath: path); test.arguments = ["-c", "import sys; assert sys.version_info >= (3,9)"]
            test.standardOutput = FileHandle.nullDevice; test.standardError = FileHandle.nullDevice
            do { try test.run(); test.waitUntilExit(); return test.terminationStatus == 0 } catch { return false }
        }
        guard let python = python else { throw StudioError(message: "Python 3.9+ is required. Install with brew install python.") }
        let bundleIdentifier=Bundle.main.bundleIdentifier ?? ""
        let appDataName=bundleIdentifier.hasSuffix(".qa") ? "LLM Coding Studio QA" : bundleIdentifier.hasSuffix(".dev") ? "LLM Coding Studio Dev" : "LLM Coding Studio"
        let folder = home.appendingPathComponent("Library/Application Support/" + appDataName, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let log = folder.appendingPathComponent("native-engine.log")
        if !FileManager.default.fileExists(atPath: log.path) { _ = FileManager.default.createFile(atPath: log.path, contents: nil) }
        let errorFile = try FileHandle(forWritingTo: log); try errorFile.seekToEnd()
        defer { try? errorFile.close() }
        let p = Process(); p.executableURL = URL(fileURLWithPath: python)
        p.arguments = ["-B", resources.appendingPathComponent("studio.py").path, "--no-browser"]
        p.currentDirectoryURL = folder
        var env = ProcessInfo.processInfo.environment.filter { ["STUDIO_MODEL_ROOT","STUDIO_ENDPOINT","STUDIO_GPUPIPELINE_SOCKET","HOME","USER","LOGNAME","TMPDIR","LANG","SHELL","PATH"].contains($0.key) || $0.key.hasPrefix("LC_") }
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:\(home.path)/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        env["PYTHONDONTWRITEBYTECODE"] = "1"; env["STUDIO_DATA"] = folder.path
        p.environment = env
        let pipe = Pipe(); p.standardOutput = pipe; p.standardError = errorFile
        p.standardInput = FileHandle.nullDevice
        try p.run()
        var accepted = false
        defer { if !accepted && p.isRunning { p.terminate() } }
        // Handshake is a single URL written by the engine, not a web page.
        let first = pipe.fileHandleForReading.availableData
        guard let line = String(data: first, encoding: .utf8)?.split(separator: "\n").first,
              let u = URL(string: String(line)), u.host == "127.0.0.1", let port = u.port,
              let t = u.fragment, !t.isEmpty, let endpoint = URL(string: "http://127.0.0.1:\(port)") else {
            throw StudioError(message: "Engine failed to start. Inspect \(log.path).")
        }
        process = p; base = endpoint; token = t; accepted = true
        let config = URLSessionConfiguration.ephemeral; config.timeoutIntervalForRequest = 7200; config.timeoutIntervalForResource = 86400; config.connectionProxyDictionary = [:]
        session = URLSession(configuration: config)
    }
    func request(_ path: String, _ data: JSON = [:]) throws -> URLRequest {
        var r = URLRequest(url: base.appendingPathComponent("api").appendingPathComponent(path))
        r.timeoutInterval = path == "chat" ? 7200 : 60
        r.httpMethod = "POST"; r.setValue(token, forHTTPHeaderField: "X-Studio-Token"); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: data); return r
    }
    func call(_ path: String, _ body: JSON = [:]) async throws -> Any {
        let (data,response) = try await session.data(for: request(path,body))
        let value = try JSONSerialization.jsonObject(with: data)
        if let error = (value as? JSON)?["error"] as? String { throw StudioError(message:error) }
        guard let h = response as? HTTPURLResponse, (200..<300).contains(h.statusCode) else { throw StudioError(message:"Engine request failed.") }
        return value
    }
    func close() { session.invalidateAndCancel(); if process.isRunning { process.terminate() } }
    deinit { close() }
}

@MainActor final class Studio: ObservableObject {
    @Published var appearance = StudioPalette.appearance
    @Published var mode = "coding" {
        didSet { if mode != oldValue, let preferred = setupModel { model = preferred } }
    }
    private var setupModel: String? {
        guard let choices = config["mode_models"] as? [String:String], let path = choices[mode] else { return nil }
        return models.first { $0.path == path }?.id
    }
    @Published var model = ""
    @Published var prompt = ""
    @Published var status = "Starting native engine…"
    @Published var warning = ""
    @Published var models: [Model] = []
    @Published var entries: [Entry] = []
    @Published var directory = "."
    @Published var workspace = ""
    @Published var root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Models").path
    @Published var library: [LibraryItem] = []
    @Published var showLibrary = false
    @Published var histories: [String:[Message]] = ["chat":[],"agent":[],"coding":[]]
    @Published var recentConversations: [RecentConversation] = []
    @Published var showRecentConversations = false
    @Published var attachments: [SourceAttachment] = []
    @Published var contextInfo: JSON = [:]
    @Published var activity: [String] = []
    @Published var proposals: [JSON] = []
    @Published var path = ""
    @Published var editor = ""
    @Published var selectedText = ""
    @Published var page: Page?
    @Published var offsetInput = "0"
    @Published var saving = false
    @Published var opening = false
    @Published var running = false
    @Published var autoRoute = false
    @Published var team = false
    @Published var applePlan = true
    @Published var allowWrite = false
    @Published var allowTerminal = false
    @Published var allowWeb = false
    @Published var steps = 24
    @Published var config: JSON = [:]
    @Published var dashboard: JSON = [:]
    @Published var runtimeFeedback: JSON = [:]
    @Published var appleStatus = "Not checked"
    @Published var showSettings = false
    @Published var showBrowser = false
    @Published var showPerformance = false
    @Published var terminalRunning = false
    @Published var persistentFolderBookmarks: [PersistentFolderBookmark] = []
    @Published var folderAccessStatus: [String:String] = [:]
    private var engine: Engine?
    private var activeFolderScopes: [String:URL] = [:]
    private var pageHistory: [Int64] = []
    private var directoryWatcher: DispatchSourceFileSystemObject?
    private var directoryWatchURL: URL?
    private var directoryRefreshTask: Task<Void,Never>?
    private var directoryLoadID = UUID()
    var dirty: Bool { page.map { $0.content != editor } ?? false }
    var ready: Bool { engine != nil }
    var currentMessages: [Message] { histories[mode] ?? [] }
    var contextSummary: String? {
        guard let capacity=contextInfo["capacity"] as? Int else{return nil}
        let input=contextInfo["input_tokens"] as? Int ?? 0;let reserve=contextInfo["output_reserve"] as? Int ?? 0
        let estimator=contextInfo["estimator"] as? String ?? "unknown estimate";let source=contextInfo["capacity_source"] as? String ?? "capacity source unknown"
        return "Context \(input) / \(capacity) tokens · \(reserve) output reserved · \(estimator) · \(source)"
    }
    var locked: Bool { running || terminalRunning || ((dashboard["progress"] as? JSON)?["running"] as? Bool == true) }
    func setAppearance(_ value: StudioAppearance) { appearance = value; UserDefaults.standard.set(value.rawValue, forKey: "studioAppearance") }
    func handle(_ error: Error) { warning = error.localizedDescription; status = "Action failed" }
    func boot() async {
        guard engine == nil else { return }
        do {
            restorePersistentFolderAccess()
            engine = try await Task.detached(priority: .userInitiated) { try Engine() }.value
            try await readConfig(); try await loadDirectory("."); try await loadSession(); await scan(); await refreshPerformance()
            status = "Ready · Native macOS"
        } catch { handle(error) }
    }
    func shutdown() {
        stopDirectoryWatcher()
        for url in activeFolderScopes.values { url.stopAccessingSecurityScopedResource() }
        activeFolderScopes.removeAll()
        engine?.close(); engine=nil
    }
    func api(_ route: String, _ data: JSON = [:]) async throws -> Any {
        guard let engine = engine else { throw StudioError(message:"Engine is not running.") }; return try await engine.call(route,data)
    }
    func readConfig() async throws { config = try await api("settings") as? JSON ?? [:]; workspace=config["workspace"] as? String ?? ""; root=config["root"] as? String ?? root }
    func scan() async {
        status="Scanning local models…";var refresh=true
        for _ in 0..<40 {
            if Task.isCancelled{return}
            do {
                let r=try await api("models",["refresh":refresh]) as? JSON ?? [:];refresh=false
                if r["scanning"] as? Bool == true { status="Scanning local models…";try? await Task.sleep(nanoseconds:1_000_000_000);continue }
                if let error=r["scan_error"] as? String,!error.isEmpty { throw StudioError(message:"Model scan failed: \(error)") }
                models=try decode(r["models"] ?? [],as:[Model].self);library=(try? decode(r["library"] ?? [],as:[LibraryItem].self)) ?? []
                let a=r["apple"] as? JSON ?? [:];appleStatus=(a["available"] as? Bool == true ? "Available" : "Unavailable") + " · " + (a["reason"] as? String ?? "")
                if !models.contains(where:{$0.id==model}) { model=setupModel ?? (r["roles"] as? JSON)?["chat"] as? String ?? models.first?.id ?? "" }
                let warnings=r["warnings"] as? [String] ?? [];status="\(models.count) chat models · \(library.filter{$0.files > 0}.count) catalog packages detected";if models.isEmpty { warning=warnings.joined(separator:"\n") };return
            } catch { handle(error);return }
        }
        warning="Model discovery did not finish within 40 seconds. Check that the model volume is available, then retry with Refresh.";status="Model scan timed out"
    }
    func stopDirectoryWatcher() {
        directoryRefreshTask?.cancel(); directoryRefreshTask=nil
        directoryWatcher?.cancel(); directoryWatcher=nil; directoryWatchURL=nil
    }
    func watchDirectory(_ rel: String) {
        let url=URL(fileURLWithPath:workspace,isDirectory:true).appendingPathComponent(rel).standardizedFileURL
        guard directoryWatchURL != url else{return}
        directoryWatcher?.cancel(); directoryWatcher=nil; directoryWatchURL=nil
        let fd=Darwin.open(url.path,O_EVTONLY)
        guard fd >= 0 else { warning="Cannot watch the current project directory for external changes.";return }
        let source=DispatchSource.makeFileSystemObjectSource(fileDescriptor:fd,eventMask:[.write,.extend,.delete,.rename,.attrib],queue:.main)
        directoryWatchURL=url;directoryWatcher=source
        source.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.directoryWatchURL == url else{return}
                self.directoryRefreshTask?.cancel()
                self.directoryRefreshTask=Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds:250_000_000)
                    guard !Task.isCancelled,let self,self.directoryWatchURL == url else{return}
                    do { try await self.loadDirectory(rel) } catch { self.handle(error) }
                }
            }
        }
        source.setCancelHandler { Darwin.close(fd) };source.resume()
    }
    func loadDirectory(_ rel: String) async throws {
        let requestID=UUID();directoryLoadID=requestID
        let value=try await api("tree",["path":rel])
        guard directoryLoadID==requestID else{return}
        entries=try decode(value,as:[Entry].self);directory=rel;watchDirectory(rel)
    }
    func browse(_ rel: String) async { do { try await loadDirectory(rel) } catch { handle(error) } }
    func canDiscard() -> Bool {
        if !dirty { return true }; let a=NSAlert(); a.messageText="Discard unsaved edits?"; a.informativeText="Save the current page first to preserve your changes."; a.addButton(withTitle:"Keep Editing"); a.addButton(withTitle:"Discard Changes"); return a.runModal() == .alertSecondButtonReturn
    }
    func open(_ rel: String, offset: Int64 = 0, remember: Bool = false) async {
        guard !opening && !saving && !locked && canDiscard() else { return }
        opening=true; defer { opening=false }
        do {
            let r=try await api("page",["path":rel,"offset":offset]); let new=try decode(r,as:Page.self)
            if remember && rel==path, let previous=page { pageHistory.append(previous.offset) } else if rel != path || offset==0 { pageHistory=[] }
            path=rel; page=new; editor=new.content; selectedText=""; offsetInput=String(new.offset); mode="coding"; status="Opened \(rel) · \(byteLabel(new.size))"
        } catch { handle(error) }
    }
    func next() async { if let p=page, p.end<p.size { await open(path,offset:p.end,remember:true) } }
    func previous() async {
        guard let p=page,p.offset>0,!opening,!saving,!running,canDiscard() else{return}
        let old=pageHistory.last; let target=old ?? max(0,p.offset-1048576)
        // Restore original buffer to avoid a duplicate discard confirmation; retain it on failure.
        let edited=editor; editor=p.content; await open(path,offset:target); if page?.offset==p.offset { editor=edited } else if old != nil && !pageHistory.isEmpty { _=pageHistory.popLast() }
    }
    func save() async {
        guard let p=page, dirty,!saving,!opening,!locked else{return}; saving=true; defer{saving=false}
        let text=editor
        do { let r=try await api("save-page",["path":path,"offset":p.offset,"end":p.end,"version":p.version,"content":text]); page=try decode(r,as:Page.self); pageHistory=[]; status="Saved \(path)" } catch{handle(error)}
    }
    func chooseWorkspace() async {
        guard !locked && canDiscard() else{return}
        let panel=NSOpenPanel();panel.canChooseDirectories=true;panel.canChooseFiles=false;panel.allowsMultipleSelection=false;panel.prompt="Open Project"
        guard panel.runModal() == .OK, let url=panel.url else{return}
        do {
            rememberFolderAccess(url)
            if !workspace.isEmpty { try await persist() }
            _=try await api("config",["workspace":url.path]); try await readConfig(); path="";page=nil;editor="";selectedText="";pageHistory=[];activity=[];proposals=[];try await loadDirectory(".");try await loadSession();status="Project opened"
        }catch{handle(error)}
    }
    func addPersistentFolderAccess() {
        let panel=NSOpenPanel();panel.title="Keep Folder Access";panel.message="Choose a folder Studio should remember for future sessions. macOS privacy permissions still control what the app can access.";panel.canChooseDirectories=true;panel.canChooseFiles=false;panel.allowsMultipleSelection=false;panel.prompt="Remember Folder"
        guard panel.runModal() == .OK, let url=panel.url else{return}
        rememberFolderAccess(url)
    }
    func rememberFolderAccess(_ url:URL) {
        do {
            let options:URL.BookmarkCreationOptions=ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] == nil ? [] : [.withSecurityScope]
            let bookmark=try url.bookmarkData(options:options,includingResourceValuesForKeys:nil,relativeTo:nil)
            var entries=persistentFolderBookmarks.filter{$0.path != url.path}
            entries.append(PersistentFolderBookmark(path:url.path,data:bookmark))
            persistentFolderBookmarks=entries.sorted{$0.path.localizedStandardCompare($1.path) == .orderedAscending}
            UserDefaults.standard.set(try JSONEncoder().encode(persistentFolderBookmarks),forKey:"persistentFolderBookmarks")
            let started=url.startAccessingSecurityScopedResource()
            if started { activeFolderScopes[url.path]=url;folderAccessStatus[url.path]="Available for this session" }
            else { folderAccessStatus[url.path]="Bookmark saved · macOS permission is managed by the system" }
            status="Remembered folder access for \(url.lastPathComponent)"
        } catch { handle(error) }
    }
    private func restorePersistentFolderAccess() {
        guard let data=UserDefaults.standard.data(forKey:"persistentFolderBookmarks"),let entries=try? JSONDecoder().decode([PersistentFolderBookmark].self,from:data) else{return}
        var restored:[PersistentFolderBookmark]=[]
        for entry in entries {
            do {
                var stale=false
                let options:URL.BookmarkResolutionOptions=ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] == nil ? [] : [.withSecurityScope]
                let url=try URL(resolvingBookmarkData:entry.data,options:options,relativeTo:nil,bookmarkDataIsStale:&stale)
                let creationOptions:URL.BookmarkCreationOptions=ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] == nil ? [] : [.withSecurityScope]
                let updated=PersistentFolderBookmark(path:url.path,data:stale ? try url.bookmarkData(options:creationOptions,includingResourceValuesForKeys:nil,relativeTo:nil) : entry.data)
                restored.append(updated)
                if url.startAccessingSecurityScopedResource() { activeFolderScopes[url.path]=url;folderAccessStatus[url.path]="Available for this session" }
                else { folderAccessStatus[url.path]="Remembered · macOS permission may be required" }
            } catch { folderAccessStatus[entry.path]="Bookmark needs to be selected again" }
        }
        persistentFolderBookmarks=restored
        if let saved=try? JSONEncoder().encode(restored) { UserDefaults.standard.set(saved,forKey:"persistentFolderBookmarks") }
    }
    func removePersistentFolderAccess(_ item:PersistentFolderBookmark) {
        if let url=activeFolderScopes.removeValue(forKey:item.path) { url.stopAccessingSecurityScopedResource() }
        persistentFolderBookmarks.removeAll{$0.id==item.id};folderAccessStatus.removeValue(forKey:item.path)
        if let data=try? JSONEncoder().encode(persistentFolderBookmarks) { UserDefaults.standard.set(data,forKey:"persistentFolderBookmarks") }
    }
    func copyLastCode() {
        guard let response=currentMessages.last(where:{$0.role=="assistant"})?.content else{return}
        let blocks=response.components(separatedBy:"```")
        var code=response
        if blocks.count>=3,let newline=blocks[1].firstIndex(of:"\n"){ code=String(blocks[1][blocks[1].index(after:newline)...]) }
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(code,forType:.string); status="Copied assistant output to clipboard"
    }
    func applySettings(_ values: JSON) async {
        guard !locked else{return}
        do{_=try await api("config",values);try await readConfig();showSettings=false;await scan()}catch{handle(error)}
    }
    func loadSession() async throws {
        let r=try await api("session") as? JSON ?? [:]
        let loaded=(try? decode(r["histories"] ?? [:],as:[String:[Message]].self)) ?? [:]
        histories=["chat":loaded["chat"] ?? [],"coding":loaded["coding"] ?? [],"agent":loaded["agent"] ?? []]
    }
    func persist() async throws {
        let normalized:[String:[Message]]=["chat":histories["chat"] ?? [],"coding":histories["coding"] ?? [],"agent":histories["agent"] ?? []]
        let data=try JSONEncoder().encode(normalized); let object=try JSONSerialization.jsonObject(with:data);_=try await api("save-session",["histories":object])
    }
    func appendReply(_ s: String, to m: String) { guard var arr=histories[m], !arr.isEmpty else{return};arr[arr.count-1].content += s;histories[m]=arr }
    func attachFiles() async {
        guard !locked,let _=engine else{return}
        let panel=NSOpenPanel();panel.title="Attach files";panel.message="Text, code, Office documents, PDFs, and TIFF images are extracted locally and attached to this project’s context.";panel.canChooseFiles=true;panel.canChooseDirectories=false;panel.allowsMultipleSelection=true
        guard panel.runModal() == .OK else{return}
        await ingestFiles(panel.urls)
    }
    func ingestFiles(_ urls:[URL]) async {
        guard !locked,engine != nil else{return}
        var failures:[String]=[],added=0
        for url in urls {
            let scoped=url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do { let meta=try decode(await api("ingest-file",["path":url.path]),as:SourceAttachment.self);attachments.append(meta);added+=1 }
            catch { failures.append("\(url.lastPathComponent): \(error.localizedDescription)") }
        }
        if added>0 { status="Attached \(added) file(s) to context" }
        if !failures.isEmpty { warning=failures.joined(separator:"\n");status=added>0 ? "Attached \(added) file(s), some files failed" : "Attachment failed" }
    }
    func droppedURL(_ provider:NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier:UTType.fileURL.identifier,options:nil) { item,_ in
                if let url=item as? URL { continuation.resume(returning:url) }
                else if let url=item as? NSURL { continuation.resume(returning:url as URL) }
                else if let data=item as? Data { continuation.resume(returning:URL(dataRepresentation:data,relativeTo:nil)) }
                else { continuation.resume(returning:nil) }
            }
        }
    }
    func acceptDroppedFiles(_ providers:[NSItemProvider])->Bool {
        guard !locked,engine != nil else{return false}
        let files=providers.filter{$0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)}
        guard !files.isEmpty else{return false}
        Task { var urls:[URL]=[];for provider in files{if let url=await droppedURL(provider){urls.append(url)}};await ingestFiles(urls) }
        return true
    }
    func removeAttachment(_ id:String) { attachments.removeAll{$0.id==id} }
    func send() async {
        guard !locked,!saving,!opening,!model.isEmpty,!prompt.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,let eng=engine else{return}
        if mode=="agent" && dirty { warning="Save or discard the editor changes before running an agent.";return }
        let m=mode
        var user=prompt;var attached=attachments
        prompt="";running=true;activity=[];proposals=[];status="Preparing request…";warning="";defer{running=false}
        if user.utf8.count>32*1024 {
            do { let source=try decode(await api("ingest-text",["name":"Pasted source.txt","text":user]),as:SourceAttachment.self);attached.append(source);user="Please inspect the complete attached large paste and respond to the task expressed in it. Retrieve the full source artifact in bounded ranges and report any coverage limits." }
            catch { handle(error);return }
        }
        attachments=attached;status="Generating…"
        var h=histories[m] ?? [];h.append(Message(role:"user",content:user));histories[m]=h+[Message(role:"assistant",content:"")]
        var body:JSON=["mode":m,"model":model,"messages":h.map{["role":$0.role,"content":$0.content]},"steps":steps,"attachments":attached.map{["id":$0.id]},"options":["auto_route":autoRoute,"team":team,"apple_plan":applePlan,"write":allowWrite,"terminal":allowTerminal,"web":allowWeb]]
        if m=="coding",let p=page { body["file"]=["path":path,"offset":p.offset,"end":p.end,"size":p.size,"dirty":dirty,"selection":selectedText,"content":editor] }
        do {
            let (bytes,response)=try await eng.session.bytes(for:eng.request("chat",body)); guard let http=response as? HTTPURLResponse,(200..<300).contains(http.statusCode) else{throw StudioError(message:"Model engine rejected the request.")}
            for try await line in bytes.lines {
                guard let d=line.data(using:.utf8),let e=try? JSONSerialization.jsonObject(with:d) as? JSON,let type=e["type"] as? String else{continue}
                let t=e["text"] as? String ?? ""
                switch type {
                case "delta":appendReply(t,to:m)
                case "reasoning": break // Keep answer transcript separate from model reasoning.
                case "proposal":if let p=e["proposal"] as? JSON {proposals.append(p)}
                case "change":activity.append("Changed \(e["path"] as? String ?? "file")\n\(e["diff"] as? String ?? "")")
                case "status":status=t;activity.append(t)
                case "error":warning=t;status="Model error";appendReply("\nError: "+t,to:m)
                case "done":if status != "Model error" { status="Generation finished" }
                default:activity.append(t)
                }
            }
            try await persist(); attachments.removeAll(); if m=="agent"{try await loadDirectory(directory);if !path.isEmpty && !dirty { do{let r=try await api("page",["path":path,"offset":page?.offset ?? 0]);page=try decode(r,as:Page.self);editor=page?.content ?? ""}catch{status="Agent finished; editor file changed or removed. Reload manually."} }}
        }catch{handle(error);try? await persist()}
        await refreshContext()
    }
    func stop() async { do{let r=try await api("stop") as? JSON ?? [:];status=r["message"] as? String ?? "Stop requested; waiting for active operation…"}catch{handle(error)} }
    func approve(_ p: JSON) async { guard !locked,!dirty,let id=p["id"] as? String else{return}; do{_=try await api("apply",["id":id]);proposals.removeAll{($0["id"] as? String)==id};try await loadDirectory(directory);status="Applied proposal"}catch{handle(error)} }
    func clearSession() async { guard !locked else{return};histories[mode]=[];activity=[];do{try await persist()}catch{handle(error)} }
    func showRecent() async { do { recentConversations=try decode(await api("conversations",["limit":50]),as:[RecentConversation].self);showRecentConversations=true } catch { handle(error) } }
    func openConversation(_ item: RecentConversation) async {
        guard !locked else{return}
        do { let r=try await api("open-conversation",["id":item.id,"mode":item.mode]) as? JSON ?? [:]; let messages=try decode(r["messages"] ?? [],as:[Message].self);mode=item.mode;histories[item.mode]=messages;activity=[];proposals=[];showRecentConversations=false;status="Opened saved conversation" }
        catch { handle(error) }
    }
    func refreshRuntime() async { do { runtimeFeedback = try await api("runtime") as? JSON ?? [:] } catch { /* Keep last known state if engine is unavailable. */ } }
    func refreshContext() async { do { contextInfo=try await api("context") as? JSON ?? [:] } catch { /* Keep last known context budget. */ } }
    func refreshPerformance() async { do{dashboard=try await api("dashboard") as? JSON ?? [:]}catch{if showPerformance{handle(error)}} }
    func benchmark() async { guard !locked else{return};do{_=try await api("benchmark",["ids":models.filter{$0.kind != "API"}.map(\.id)]);await refreshPerformance();status="Benchmark started"}catch{handle(error)} }
    func unload() async { do{let r=try await api("unload") as? JSON ?? [:];await refreshPerformance();status=r["message"] as? String ?? "Model unloaded"}catch{handle(error)} }
}

// Real AppKit editor, not a web view. Supports native selection, undo, keyboard shortcuts, and find bar.
private enum EditorSyntax {
    static let keyword = NSColor(calibratedRed:0.43,green:0.31,blue:0.68,alpha:1)
    static let string = NSColor(calibratedRed:0.23,green:0.43,blue:0.29,alpha:1)
    static let comment = NSColor(calibratedRed:0.42,green:0.48,blue:0.42,alpha:1)
    static let number = NSColor(calibratedRed:0.69,green:0.36,blue:0.17,alpha:1)
    static let type = NSColor(calibratedRed:0.18,green:0.39,blue:0.58,alpha:1)
    static let property = NSColor(calibratedRed:0.39,green:0.38,blue:0.27,alpha:1)
    static let lineNumber = NSColor(calibratedRed:0.48,green:0.48,blue:0.43,alpha:1)

    static func apply(to view:NSTextView, path:String) {
        guard let storage=view.textStorage,storage.length>0 else{return}
        let ext=URL(fileURLWithPath:path).pathExtension.lowercased()
        let keywords: String
        switch ext {
        case "swift": keywords="actor|async|await|break|case|catch|class|continue|defer|do|else|enum|extension|false|for|func|guard|if|import|in|init|let|nil|protocol|return|self|static|struct|throw|throws|true|try|var|while"
        case "py": keywords="and|as|assert|async|await|break|class|continue|def|del|elif|else|except|False|finally|for|from|global|if|import|in|is|lambda|None|nonlocal|not|or|pass|raise|return|True|try|while|with|yield"
        case "js","jsx","ts","tsx": keywords="as|async|await|break|case|catch|class|const|continue|default|delete|do|else|export|extends|false|finally|for|from|function|if|import|in|instanceof|let|new|null|of|return|static|super|switch|this|throw|true|try|typeof|undefined|var|void|while|yield"
        case "rs": keywords="as|async|await|break|const|continue|crate|else|enum|extern|false|fn|for|if|impl|in|let|loop|match|mod|move|mut|pub|ref|return|self|Self|static|struct|super|trait|true|type|unsafe|use|where|while"
        case "go": keywords="break|case|chan|const|continue|default|defer|else|fallthrough|for|func|go|goto|if|import|interface|map|package|range|return|select|struct|switch|type|var"
        case "json","jsonc": keywords="true|false|null"
        case "sh","bash","zsh": keywords="case|do|done|elif|else|esac|fi|for|function|if|in|local|return|then|while"
        case "sql": keywords="alter|and|as|begin|by|case|create|delete|distinct|drop|else|end|from|group|having|insert|into|join|limit|not|null|on|or|order|select|set|table|then|update|values|when|where"
        default: keywords=""
        }
        let full=NSRange(location:0,length:storage.length)
        let font=NSFont(name:"FiraCode-Regular",size:13) ?? NSFont.monospacedSystemFont(ofSize:13,weight:.regular)
        storage.beginEditing()
        storage.setAttributes([.font:font,.foregroundColor:StudioPalette.editorText],range:full)
        if !keywords.isEmpty { paint(#"\b(?:\#(keywords))\b"#, color:keyword, in:storage, range:full, options:ext == "json" || ext == "jsonc" ? [.caseInsensitive] : []) }
        paint(#"\b(?:0[xX][0-9a-fA-F]+|0[bB][01]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\b"#,color:number,in:storage,range:full)
        paint(#"\b[A-Z][A-Za-z0-9_]*\b"#,color:type,in:storage,range:full)
        paint(#"(?:\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`)"#,color:string,in:storage,range:full)
        if ext=="json" || ext=="jsonc" || ext=="yaml" || ext=="yml" || ext=="toml" { paint(#"\"[^\"]+\"(?=\s*:)|^[A-Za-z_][A-Za-z0-9_-]*(?=\s*:)"#,color:property,in:storage,range:full,options:[.anchorsMatchLines]) }
        if ext=="md" || ext=="markdown" {
            paint(#"(?m)^#{1,6}\s+.*$"#,color:type,in:storage,range:full)
            paint(#"`[^`]+`"#,color:string,in:storage,range:full)
        }
        paint(#"(?m)//.*$|/\*[\s\S]*?\*/|#.*$"#,color:comment,in:storage,range:full)
        storage.endEditing()
        // NSTextView can defer its first draw while its ruler is being attached.
        // Explicitly invalidate glyph display after replacing the complete
        // attribute set so initial contents and later recolors both appear.
        view.layoutManager?.invalidateDisplay(forCharacterRange:full)
        view.needsDisplay=true
    }

    private static func paint(_ pattern:String,color:NSColor,in storage:NSTextStorage,range:NSRange,options:NSRegularExpression.Options=[]) {
        guard let regex=try? NSRegularExpression(pattern:pattern,options:options) else{return}
        for match in regex.matches(in:storage.string,range:range) { storage.addAttribute(.foregroundColor,value:color,range:match.range) }
    }
}

private final class CodeTextView:NSTextView {
    var matchingDelimiterRanges:[NSRange]=[] { didSet { needsDisplay=true } }
    override func drawBackground(in rect:NSRect) {
        super.drawBackground(in:rect)
        guard let layout=layoutManager,let container=textContainer,!matchingDelimiterRanges.isEmpty else{return}
        let origin=textContainerOrigin
        let storageLength=textStorage?.length ?? 0
        for range in matchingDelimiterRanges where range.location != NSNotFound && NSMaxRange(range)<=storageLength {
            let glyphs=layout.glyphRange(forCharacterRange:range,actualCharacterRange:nil)
            let glyphRect=layout.boundingRect(forGlyphRange:glyphs,in:container)
            let line=layout.lineFragmentRect(forGlyphAt:glyphs.location,effectiveRange:nil)
            let box=NSRect(x:glyphRect.minX+origin.x-2,y:line.minY+origin.y+1,width:max(glyphRect.width,7)+4,height:max(1,line.height-2))
            NSColor(calibratedRed:0.25,green:0.48,blue:0.38,alpha:0.12).setFill()
            NSBezierPath(roundedRect:box,xRadius:3,yRadius:3).fill()
            NSColor(calibratedRed:0.22,green:0.43,blue:0.32,alpha:0.9).setStroke()
            let outline=NSBezierPath(roundedRect:box,xRadius:3,yRadius:3);outline.lineWidth=1;outline.stroke()
        }
    }
}

private final class ComposerTextView:NSTextView {
    var onReturn: (() -> Void)?
    override func keyDown(with event: NSEvent) {
        let isReturn = event.keyCode == 36 || event.keyCode == 76 || event.charactersIgnoringModifiers == "\r"
        if isReturn && !event.modifierFlags.contains(.shift) {
            onReturn?()
            return
        }
        super.keyDown(with: event)
    }
}

private struct ComposerInput: NSViewRepresentable {
    @Binding var text: String
    let onReturn: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let storage = NSTextStorage()
        let layout = NSLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)
        let view = ComposerTextView(frame: .zero, textContainer: container)
        let scroll = NSScrollView()
        scroll.documentView = view
        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        view.delegate = context.coordinator
        view.onReturn = onReturn
        view.isRichText = false
        view.allowsUndo = true
        view.drawsBackground = false
        view.font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        view.textColor = StudioPalette.editorText
        view.textContainerInset = NSSize(width: 7, height: 7)
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = NSView.AutoresizingMask.width
        view.textContainer?.widthTracksTextView = true
        view.string = text
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let view = scroll.documentView as? ComposerTextView else { return }
        view.onReturn = onReturn
        if view.string != text { view.string = text }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ComposerInput
        init(_ parent: ComposerInput) { self.parent = parent }
        func textDidChange(_ notification: Notification) {
            guard let view = notification.object as? NSTextView, parent.text != view.string else { return }
            parent.text = view.string
        }
    }
}

private enum DelimiterMatching {
    static let pairs:[unichar:unichar]=[40:41,91:93,123:125]
    static let reverse:[unichar:unichar]=[41:40,93:91,125:123]
    private static func codeDelimiters(in source:NSString,path:String)->Set<Int> {
        let ext=URL(fileURLWithPath:path).pathExtension.lowercased()
        let hashComments=Set(["py","pyi","sh","bash","zsh","rb","pl","yaml","yml","toml","r","makefile"]).contains(ext) || URL(fileURLWithPath:path).lastPathComponent.lowercased()=="makefile"
        let slashComments=Set(["js","jsx","ts","tsx","mjs","cjs","swift","rs","go","c","h","cc","cpp","hpp","java","kt","kts","cs","php","dart","scala","css","scss","less","sql"]).contains(ext)
        var result=Set<Int>(),index=0,lineComment=false,blockComment=false
        var quote:unichar=0,triple=false,escaped=false
        while index<source.length {
            let value=source.character(at:index)
            if lineComment { if value==10 { lineComment=false };index+=1;continue }
            if blockComment {
                if value==42 && index+1<source.length && source.character(at:index+1)==47 { blockComment=false;index+=2 }
                else { index+=1 }
                continue
            }
            if quote != 0 {
                if escaped { escaped=false;index+=1;continue }
                if value==92 { escaped=true;index+=1;continue }
                if triple && value==quote && index+2<source.length && source.character(at:index+1)==quote && source.character(at:index+2)==quote { quote=0;triple=false;index+=3;continue }
                if !triple && value==quote { quote=0 }
                index+=1;continue
            }
            if hashComments && value==35 { lineComment=true;index+=1;continue }
            if slashComments && value==47 && index+1<source.length {
                let next=source.character(at:index+1)
                if next==47 { lineComment=true;index+=2;continue }
                if next==42 { blockComment=true;index+=2;continue }
            }
            if value==39 || value==34 || (ext=="sh" && value==96) {
                quote=value
                if (ext=="py" || ext=="pyi") && value != 96 && index+2<source.length && source.character(at:index+1)==value && source.character(at:index+2)==value { triple=true;index+=3;continue }
                index+=1;continue
            }
            if pairs[value] != nil || reverse[value] != nil { result.insert(index) }
            index+=1
        }
        return result
    }
    static func match(in source:NSString,at candidate:Int,path:String)->Int? {
        guard candidate>=0,candidate<source.length else{return nil}
        let delimiters=codeDelimiters(in:source,path:path)
        guard delimiters.contains(candidate) else{return nil}
        let char=source.character(at:candidate)
        if let close=pairs[char] {
            var stack=[char],index=candidate+1
            while index<source.length {
                guard delimiters.contains(index) else{index+=1;continue}
                let value=source.character(at:index)
                if pairs[value] != nil { stack.append(value) }
                else if let expected=reverse[value] {
                    guard stack.last==expected else{return nil}
                    stack.removeLast();if stack.isEmpty{return index}
                }
                index+=1
            }
            _=close
        } else if let open=reverse[char] {
            var stack=[char],index=candidate-1
            while index>=0 {
                guard delimiters.contains(index) else{index-=1;continue}
                let value=source.character(at:index)
                if reverse[value] != nil { stack.append(value) }
                else if let expected=pairs[value] {
                    guard stack.last==expected else{return nil}
                    stack.removeLast();if stack.isEmpty{return index}
                }
                index-=1
            }
            _=open
        }
        return nil
    }
    static func selection(in source:NSString,at location:Int,path:String)->[NSRange] {
        let delimiters=codeDelimiters(in:source,path:path)
        let candidates=[location,location-1]
        for index in candidates where index>=0 && index<source.length {
            guard delimiters.contains(index),let match=match(in:source,at:index,path:path) else{continue}
            return [NSRange(location:index,length:1),NSRange(location:match,length:1)]
        }
        return []
    }
}

private final class LineNumberRulerView:NSRulerView {
    weak var textView:NSTextView?
    private var lineStarts:[Int]=[0]
    private var sourceLineNumbers:[Int]=[]
    private var textLength=0
    var foldMarkers:[Int:Bool]=[:]
    var onToggleFold:((Int)->Void)?
    init(scrollView:NSScrollView,textView:NSTextView){self.textView=textView;super.init(scrollView:scrollView,orientation:.verticalRuler);updateLineCount(in:textView)}
    required init(coder:NSCoder){super.init(coder:coder)}
    func updateLineCount(in view:NSTextView,sourceLines:[Int]?=nil) {
        let source=view.string as NSString
        var starts=[0]
        if source.length>0 {
            for index in 0..<source.length where source.character(at:index)==10 { starts.append(index+1) }
        }
        lineStarts=starts
        textLength=source.length
        sourceLineNumbers=sourceLines?.count==starts.count ? sourceLines! : Array(1...starts.count)
        let digits=String(sourceLineNumbers.max() ?? starts.count)
        let sample=digits.size(withAttributes:[.font:NSFont.monospacedSystemFont(ofSize:12,weight:.medium)])
        // Reserve only the space needed by the widest line label and a small
        // breathing margin.
        let width=max(54,ceil(sample.width)+30)
        if abs(ruleThickness-width)>0.5 { ruleThickness=width }
        needsDisplay=true
    }
    private func lineNumber(atUTF16 location:Int)->Int {
        var low=0,high=lineStarts.count
        while low<high {
            let middle=(low+high)/2
            if lineStarts[middle]<=location { low=middle+1 } else { high=middle }
        }
        let displayLine=max(1,low)
        return sourceLineNumbers.indices.contains(displayLine-1) ? sourceLineNumbers[displayLine-1] : displayLine
    }
    func sourceLine(atUTF16 location:Int)->Int { lineNumber(atUTF16:location) }
    override func drawHashMarksAndLabels(in rect:NSRect) {
        // A ruler is expected to be ruleThickness wide, but macOS can pass a
        // viewport-sized dirty rect during attachment. Never let our gutter
        // background erase the document text outside the ruler's own bounds.
        let gutterRect=NSRect(x:0,y:rect.minY,width:ruleThickness,height:rect.height).intersection(bounds)
        guard !gutterRect.isNull else{return}
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect:gutterRect).addClip()
        StudioPalette.editorBackground.blended(withFraction:0.035,of:NSColor.black)?.setFill();gutterRect.fill()
        NSColor(calibratedWhite:0.35,alpha:0.13).setFill()
        NSRect(x:ruleThickness-1,y:gutterRect.minY,width:1,height:gutterRect.height).fill()
        guard let view=textView,let layout=view.layoutManager,let container=view.textContainer else{NSGraphicsContext.restoreGraphicsState();return}
        var visible=view.visibleRect
        let textOrigin=view.textContainerOrigin
        visible.origin.x-=textOrigin.x;visible.origin.y-=textOrigin.y
        let glyphs=layout.glyphRange(forBoundingRect:visible,in:container)
        // visibleRect is in this text view's own coordinate system. Using the
        // clip view's bounds here mixes two coordinate spaces and shifts the
        // ruler labels as soon as the document scrolls.
        let scrollOriginY=view.visibleRect.minY
        var lastDrawn=0
        let font=NSFont.monospacedSystemFont(ofSize:12,weight:.medium)
        layout.enumerateLineFragments(forGlyphRange:glyphs){_,used,_,glyphRange,_ in
            let chars=layout.characterRange(forGlyphRange:glyphRange,actualGlyphRange:nil)
            guard chars.location != NSNotFound,chars.location<=self.textLength else{return}
            let line=self.lineNumber(atUTF16:chars.location)
            if line != lastDrawn {
                let selected=view.selectedRange().location
                let selectedLine=self.lineNumber(atUTF16:selected)==line
                let attributes:[NSAttributedString.Key:Any]=[.font:selectedLine ? NSFont.monospacedSystemFont(ofSize:12,weight:.semibold) : font,.foregroundColor:selectedLine ? StudioPalette.editorCaret : EditorSyntax.lineNumber]
                let label=String(line),size=label.size(withAttributes:attributes)
                // `used` is in document coordinates while ruler drawing is in
                // the current viewport. Subtract the scrolled document origin
                // so labels stay beside their lines after vertical scrolling.
                let viewportY=used.minY+textOrigin.y-scrollOriginY
                if let collapsed=self.foldMarkers[line] {
                    let centerY=viewportY+used.height/2
                    let triangle=NSBezierPath()
                    if collapsed {
                        triangle.move(to:NSPoint(x:8,y:centerY+4));triangle.line(to:NSPoint(x:8,y:centerY-4));triangle.line(to:NSPoint(x:14,y:centerY));
                    } else {
                        triangle.move(to:NSPoint(x:7,y:centerY+2));triangle.line(to:NSPoint(x:15,y:centerY+2));triangle.line(to:NSPoint(x:11,y:centerY-3));
                    }
                    triangle.close();EditorSyntax.lineNumber.setFill();triangle.fill()
                }
                label.draw(at:NSPoint(x:self.ruleThickness-size.width-7,y:viewportY+1),withAttributes:attributes)
                lastDrawn=line
            }
        }
        NSGraphicsContext.restoreGraphicsState()
    }
    override func mouseDown(with event:NSEvent) {
        let point=convert(event.locationInWindow,from:nil)
        guard point.x<=24,let view=textView else{super.mouseDown(with:event);return}
        let textPoint=view.convert(event.locationInWindow,from:nil)
        let sourceLine=lineNumber(atUTF16:view.characterIndexForInsertion(at:textPoint))
        if foldMarkers[sourceLine] != nil { onToggleFold?(sourceLine) }
        else { super.mouseDown(with:event) }
    }
}

struct NativeEditor:NSViewRepresentable {
    @Binding var text:String;@Binding var selection:String;@Binding var position:String
    @Binding var foldedBlocks:Int;@Binding var foldableLines:[Int];@Binding var expandAllRequest:Int;@Binding var foldAtCursorRequest:Int
    var path:String;var editable:Bool
    func makeCoordinator()->Coordinator{Coordinator(self)}
    func makeNSView(context:Context)->NSScrollView {
        let scroll=NSScrollView();scroll.hasVerticalScroller=true;scroll.hasHorizontalScroller=true;scroll.autohidesScrollers=true;scroll.borderType = .noBorder;scroll.drawsBackground=false
        let view=CodeTextView(frame:NSRect(x:0,y:0,width:scroll.contentSize.width,height:scroll.contentSize.height));view.delegate=context.coordinator;view.font=NSFont(name:"FiraCode-Regular",size:13) ?? NSFont.monospacedSystemFont(ofSize:13,weight:.regular);view.textColor=StudioPalette.editorText;view.backgroundColor=StudioPalette.editorBackground;view.drawsBackground=true;view.insertionPointColor=StudioPalette.editorCaret;view.isRichText=false;view.allowsUndo=true;view.usesFindBar=true;view.isIncrementalSearchingEnabled=true;view.isAutomaticQuoteSubstitutionEnabled=false;view.isAutomaticDashSubstitutionEnabled=false;view.isAutomaticTextReplacementEnabled=false;view.isAutomaticSpellingCorrectionEnabled=false;view.isContinuousSpellCheckingEnabled=false;view.isAutomaticLinkDetectionEnabled=false;view.isVerticallyResizable=true;view.isHorizontallyResizable=true;view.autoresizingMask=[.width];view.minSize=NSSize(width:0,height:0);view.maxSize=NSSize(width:CGFloat.greatestFiniteMagnitude,height:CGFloat.greatestFiniteMagnitude);view.textContainer?.containerSize=NSSize(width:CGFloat.greatestFiniteMagnitude,height:CGFloat.greatestFiniteMagnitude);view.textContainer?.widthTracksTextView=false;view.textContainerInset=NSSize(width:10,height:10);view.string=text;view.isEditable=editable;scroll.documentView=view
        // Configure ruler slots before attaching the custom ruler. AppKit may
        // otherwise size the ruler as the full scroll-view viewport and paint
        // over the document view on first presentation.
        scroll.hasVerticalRuler=true;scroll.rulersVisible=true
        scroll.contentView.postsBoundsChangedNotifications=true
        let ruler=LineNumberRulerView(scrollView:scroll,textView:view);scroll.verticalRulerView=ruler;context.coordinator.ruler=ruler
        // On this AppKit layout the ruler occupies the leading part of the
        // text view's visible area. Start glyphs after it so the first code
        // characters cannot sit beneath the line-number labels.
        view.textContainerInset=NSSize(width:ruler.ruleThickness+10,height:10)
        ruler.onToggleFold={[weak coordinator=context.coordinator] line in coordinator?.toggleFold(atSourceLine:line)}
        context.coordinator.installSource(text,into:view,resetFolds:true)
        context.coordinator.rulerObserver=NotificationCenter.default.addObserver(forName:NSView.boundsDidChangeNotification,object:scroll.contentView,queue:.main){[weak ruler] _ in ruler?.needsDisplay=true}
        view.setSelectedRange(NSRange(location:0,length:0));EditorSyntax.apply(to:view,path:path);context.coordinator.updatePosition(view);context.coordinator.updateDelimiterHighlight(view)
        return scroll
    }
    func updateNSView(_ scroll:NSScrollView,context:Context){context.coordinator.parent=self;guard let view=scroll.documentView as? CodeTextView else{return};if context.coordinator.sourceText != text {context.coordinator.installSource(text,into:view,resetFolds:true);view.setSelectedRange(NSRange(location:0,length:0));view.scrollRangeToVisible(NSRange(location:0,length:0));view.undoManager?.removeAllActions();context.coordinator.scheduleHighlight(view)};if context.coordinator.lastExpandAllRequest != expandAllRequest{context.coordinator.lastExpandAllRequest=expandAllRequest;context.coordinator.expandAll(in:view)};if context.coordinator.lastFoldAtCursorRequest != foldAtCursorRequest{context.coordinator.lastFoldAtCursorRequest=foldAtCursorRequest;let line=context.coordinator.ruler?.sourceLine(atUTF16:view.selectedRange().location) ?? 1;context.coordinator.toggleFold(atSourceLine:line)};view.isEditable=editable && context.coordinator.foldedLines.isEmpty;context.coordinator.updatePosition(view)}
    final class Coordinator:NSObject,NSTextViewDelegate {
        var parent:NativeEditor;var updating=false;fileprivate weak var ruler:LineNumberRulerView?;var rulerObserver:NSObjectProtocol?;var highlightWork:DispatchWorkItem?;var sourceText="";var foldedLines:Set<Int>=[];var blockPairs:[Int:Int]=[:];var renderedLineMap:[Int]=[];var lastExpandAllRequest=0;var lastFoldAtCursorRequest=0
        init(_ p:NativeEditor){parent=p}
        deinit{if let rulerObserver{NotificationCenter.default.removeObserver(rulerObserver)}}
        func scheduleHighlight(_ view:NSTextView){highlightWork?.cancel();let work=DispatchWorkItem{[weak self,weak view] in guard let self,let view else{return};EditorSyntax.apply(to:view,path:self.parent.path);self.updateDelimiterHighlight(view);self.ruler?.needsDisplay=true};highlightWork=work;DispatchQueue.main.asyncAfter(deadline:.now()+0.09,execute:work)}
        func updatePosition(_ view:NSTextView){let ns=view.string as NSString,location=min(max(0,view.selectedRange().location),ns.length);let prefix=ns.substring(to:location);let line=prefix.reduce(1){$1=="\n" ? $0+1 : $0};let lineStart=(prefix as NSString).range(of:"\n",options:.backwards).location;let column=location-(lineStart == NSNotFound ? 0 : lineStart+1)+1;let displayedLine=ruler?.sourceLine(atUTF16:location) ?? line;parent.position="Ln \(displayedLine), Col \(column)"}
        func updateDelimiterHighlight(_ view:NSTextView){guard let code=view as? CodeTextView else{return};code.matchingDelimiterRanges=DelimiterMatching.selection(in:view.string as NSString,at:view.selectedRange().location,path:parent.path)}
        func textDidChange(_ notification:Notification){guard !updating,let view=notification.object as? CodeTextView else{return};sourceText=view.string;parent.text=sourceText;foldedLines=[];parent.foldedBlocks=0;rebuildBlocks();render(in:view);updatePosition(view);updateDelimiterHighlight(view);scheduleHighlight(view)}
        func textViewDidChangeSelection(_ notification:Notification){guard !updating,let view=notification.object as? CodeTextView else{return};let ns=view.string as NSString,r=view.selectedRange();if r.location != NSNotFound && NSMaxRange(r)<=ns.length{parent.selection=ns.substring(with:r);updatePosition(view);updateDelimiterHighlight(view);ruler?.needsDisplay=true}}
        fileprivate func installSource(_ source:String,into view:CodeTextView,resetFolds:Bool) {
            sourceText=source
            if resetFolds { foldedLines=[] }
            rebuildBlocks();render(in:view)
        }
        private func rebuildBlocks() {
            blockPairs=[:]
            let source=sourceText as NSString
            var stack:[(offset:Int,line:Int)]=[],line=1
            if source.length>0 {
                for index in 0..<source.length {
                    let char=source.character(at:index)
                    if char==123 { stack.append((index,line)) }
                    else if char==125,let open=stack.popLast(),line>open.line+1 { blockPairs[open.line]=line }
                    if char==10 { line+=1 }
                }
            }
            if URL(fileURLWithPath:parent.path).pathExtension.lowercased()=="py" {
                let lines=sourceText.components(separatedBy:"\n")
                let blockWords=["def ","async def ","class ","if ","elif ","else:","for ","while ","try:","except","finally:","with ","match ","case "]
                for index in lines.indices {
                    let raw=lines[index],trimmed=raw.trimmingCharacters(in:.whitespacesAndNewlines)
                    guard trimmed.hasSuffix(":"),blockWords.contains(where:{trimmed.hasPrefix($0)}) else{continue}
                    let baseIndent=raw.prefix{$0==" " || $0=="\t"}.count
                    var firstBody:Int?=nil
                    for next in (index+1)..<lines.count {
                        let candidate=lines[next]
                        if candidate.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty { continue }
                        let indent=candidate.prefix{$0==" " || $0=="\t"}.count
                        if indent>baseIndent { firstBody=next }
                        break
                    }
                    guard let firstBody else{continue}
                    var afterBody=lines.count
                    if firstBody+1<lines.count {
                        for next in (firstBody+1)..<lines.count {
                            let candidate=lines[next]
                            if candidate.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty { continue }
                            let indent=candidate.prefix{$0==" " || $0=="\t"}.count
                            if indent<=baseIndent { afterBody=next;break }
                        }
                    }
                    blockPairs[index+1]=afterBody+1
                }
            }
            foldedLines=foldedLines.filter{blockPairs[$0] != nil}
            parent.foldableLines=blockPairs.keys.sorted()
        }
        private func render(in view:CodeTextView) {
            let lines=sourceText.components(separatedBy:"\n")
            var output="",mapping:[Int]=[],index=0
            while index<lines.count {
                let sourceLine=index+1
                mapping.append(sourceLine);output+=lines[index]
                if index<lines.count-1 { output+="\n" }
                if foldedLines.contains(sourceLine),let closing=blockPairs[sourceLine],closing>sourceLine+1 {
                    let count=closing-sourceLine-1
                    let indent=String(lines[index].prefix{ $0==" " || $0=="\t" })
                    output+="\(indent)··· \(count) lines folded ···"
                    if closing<=lines.count || sourceText.hasSuffix("\n") { output+="\n" }
                    mapping.append(sourceLine+1)
                    index=closing-1
                }
                index+=1
            }
            if sourceText.hasSuffix("\n"),output.hasSuffix("\n"),mapping.count<output.components(separatedBy:"\n").count { mapping.append(lines.count) }
            renderedLineMap=mapping
            if view.string != output {
                updating=true;view.string=output;view.undoManager?.removeAllActions();updating=false
                EditorSyntax.apply(to:view,path:parent.path)
            }
            view.isEditable=parent.editable && foldedLines.isEmpty
            view.matchingDelimiterRanges=DelimiterMatching.selection(in:output as NSString,at:view.selectedRange().location,path:parent.path)
            if let ruler {
                ruler.updateLineCount(in:view,sourceLines:mapping)
                ruler.foldMarkers=Dictionary(uniqueKeysWithValues:blockPairs.keys.map{($0,foldedLines.contains($0))})
                ruler.needsDisplay=true
            }
            parent.foldedBlocks=foldedLines.count
        }
        func toggleFold(atSourceLine line:Int) {
            guard blockPairs[line] != nil,let view=ruler?.textView as? CodeTextView else{return}
            if foldedLines.contains(line){foldedLines.remove(line)}else{foldedLines.insert(line)}
            render(in:view)
            let displayLine=renderedLineMap.firstIndex(of:line).map{$0+1} ?? 1
            view.setSelectedRange(NSRange(location:displayOffset(forLine:displayLine,in:view.string),length:0))
            view.scrollRangeToVisible(view.selectedRange());view.isEditable=parent.editable && foldedLines.isEmpty
            updatePosition(view);updateDelimiterHighlight(view)
        }
        fileprivate func expandAll(in view:CodeTextView) {
            guard !foldedLines.isEmpty else{return}
            foldedLines=[];render(in:view);view.setSelectedRange(NSRange(location:0,length:0));view.isEditable=parent.editable
            view.scrollRangeToVisible(NSRange(location:0,length:0));updatePosition(view);updateDelimiterHighlight(view)
        }
        private func displayOffset(forLine line:Int,in source:String)->Int {
            let ns=source as NSString
            guard line>1 else{return 0}
            var cursor=0
            for _ in 1..<line {
                let range=ns.range(of:"\n",options:[],range:NSRange(location:cursor,length:ns.length-cursor))
                if range.location==NSNotFound{return ns.length}
                cursor=NSMaxRange(range)
            }
            return cursor
        }
    }
}

@MainActor struct StudioView: View {
    @ObservedObject var s: Studio
    @State private var dropTargeted=false
    @State private var editorPosition="Ln 1, Col 1"
    @State private var editorFoldedBlocks=0
    @State private var editorFoldableLines:[Int]=[]
    @State private var editorExpandAllRequest=0
    @State private var editorFoldAtCursorRequest=0
    @State private var showCodeReviewDesign=false
    var body: some View {
        ZStack {
            LinearGradient(colors:[StudioPalette.canvas,StudioPalette.panel,StudioPalette.canvas],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
            RadialGradient(colors:[StudioPalette.violet.opacity(0.10),.clear],center:.topTrailing,startRadius:10,endRadius:760).ignoresSafeArea()
            VStack(spacing:0){
            HStack(spacing:12){
                Text("LS").font(.system(size:12,weight:.bold,design:.rounded)).foregroundStyle(.white).frame(width:32,height:32).background(LinearGradient(colors:[Color(red:0.51,green:0.45,blue:0.96),Color(red:0.34,green:0.28,blue:0.80)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:9))
                VStack(alignment:.leading,spacing:1){Text("LLM Coding Studio").font(.headline).foregroundStyle(StudioPalette.ink);Text("LOCAL WORKBENCH").font(.system(size:9,weight:.semibold,design:.rounded)).tracking(1.2).foregroundStyle(StudioPalette.muted)}
                Spacer(minLength:8)
                HStack(spacing:3){ForEach(StudioMode.allCases){mode in Button{withAnimation(.easeInOut(duration:0.16)){s.mode=mode.rawValue}}label:{Image(systemName:mode.symbolName).font(.system(size:mode == .coding ? 13 : 15,weight:.semibold)).frame(width:38,height:30).foregroundStyle(s.mode == mode.rawValue ? StudioPalette.ink : StudioPalette.muted).background(s.mode == mode.rawValue ? StudioPalette.panelRaised : .clear,in:RoundedRectangle(cornerRadius:7))}.buttonStyle(.plain).help(mode.title).accessibilityLabel("\(mode.title) mode").accessibilityValue(s.mode == mode.rawValue ? "Selected" : "Not selected")}}.padding(4).background(StudioPalette.canvas.opacity(0.8),in:RoundedRectangle(cornerRadius:10)).overlay(RoundedRectangle(cornerRadius:10).stroke(StudioPalette.panelLine.opacity(0.7),lineWidth:1)).disabled(s.running)
                Spacer(minLength:8)
                HStack(spacing:7){Text("◉").font(.system(size:13,weight:.semibold)).foregroundStyle(StudioPalette.cyan);Picker("Model",selection:$s.model){Text("Select model").tag("");ForEach(s.models){m in Text(m.name).tag(m.id)}}.labelsHidden().frame(minWidth:175,maxWidth:305).disabled(s.locked)}.padding(.horizontal,9).padding(.vertical,5).background(StudioPalette.panelRaised,in:RoundedRectangle(cornerRadius:9))
                HStack(spacing:2){ForEach(StudioAppearance.allCases,id:\.self){appearance in Button{withAnimation(.easeInOut(duration:0.22)){s.setAppearance(appearance)}}label:{HStack(spacing:5){StudioAppearanceIcon(appearance:appearance,color:s.appearance == appearance ? StudioPalette.ink : StudioPalette.muted);Text(appearance.shortTitle).font(.system(size:10,weight:.semibold))}.padding(.horizontal,8).frame(height:28).foregroundStyle(s.appearance == appearance ? StudioPalette.ink : StudioPalette.muted).background(s.appearance == appearance ? StudioPalette.panelRaised : .clear,in:Capsule())}.buttonStyle(.plain).help(appearance.title).accessibilityLabel(appearance.title).accessibilityValue(s.appearance == appearance ? "Selected" : "Not selected")}}.padding(3).background(StudioPalette.canvas.opacity(0.85),in:Capsule()).overlay(Capsule().stroke(StudioPalette.panelLine.opacity(0.7),lineWidth:1))
                Button{Task{if s.ready{await s.scan()}else{await s.boot()}}}label:{Image(systemName:"arrow.clockwise")}.buttonStyle(.bordered).tint(StudioPalette.cyan).help("Rescan models / retry engine").disabled(s.locked)
                Button{s.showLibrary=true}label:{Image(systemName:"books.vertical")}.buttonStyle(.bordered).tint(StudioPalette.muted).help("Model library and specialist assets")
                Button{s.showPerformance=true}label:{Image(systemName:"gauge.with.dots.needle.33percent")}.buttonStyle(.bordered).tint(StudioPalette.muted).help("Performance")
                Button{withAnimation(.easeInOut(duration:0.18)){s.showBrowser.toggle()}}label:{Image(systemName:"globe")}.buttonStyle(.bordered).tint(s.showBrowser ? StudioPalette.cyan : StudioPalette.muted).help(s.showBrowser ? "Return to workspace" : "Open in-screen browser").accessibilityLabel(s.showBrowser ? "Return to workspace" : "Open in-screen browser")
                Button{showCodeReviewDesign=true}label:{Image(systemName:"sparkle.magnifyingglass")}.buttonStyle(.bordered).tint(StudioPalette.muted).help("Automatic code review design preview").accessibilityLabel("Automatic code review design preview")
                Button{s.showSettings=true}label:{Image(systemName:"gearshape")}.buttonStyle(.bordered).tint(StudioPalette.muted).help("Settings")
            }.padding(.horizontal,18).padding(.vertical,12).background(StudioPalette.panel.opacity(0.92))
            Rectangle().fill(StudioPalette.panelLine.opacity(0.65)).frame(height:1)
            if s.showBrowser {
                NativeBrowserWorkspace().frame(maxWidth:.infinity,maxHeight:.infinity).padding(12)
            } else { HSplitView{
                sidebar.frame(minWidth:190,idealWidth:235,maxWidth:330)
                if s.mode=="coding"{
                    HSplitView{editorPane.frame(minWidth:300,idealWidth:600);conversation.frame(minWidth:300,idealWidth:370)}
                }else{
                    HSplitView{conversation.frame(minWidth:340,idealWidth:700);if s.mode=="agent"{activityPane.frame(minWidth:260,idealWidth:350)}}
                }
            }}
            if s.running || (s.runtimeFeedback["phase"] as? String == "failed") || (s.runtimeFeedback["phase"] as? String == "loading") || ((s.dashboard["progress"] as? JSON)?["running"] as? Bool == true) { RuntimeFeedbackPane(s:s) }
            if !s.warning.isEmpty{HStack(alignment:.top){Image(systemName:"exclamationmark.triangle");Text(s.warning).font(.caption).textSelection(.enabled).lineLimit(5);Spacer();Button{ s.warning="" }label:{Image(systemName:"xmark")}.buttonStyle(.plain)}.padding(8).background(Color.orange.opacity(0.13))}
            Rectangle().fill(StudioPalette.panelLine.opacity(0.65)).frame(height:1)
            HStack{Circle().fill(s.ready ? StudioPalette.mint : StudioPalette.cyan).frame(width:7,height:7);Text(s.status).lineLimit(1);Spacer();Text("Apple Intelligence: \(s.appleStatus.split(separator:"·").first.map { String($0) } ?? s.appleStatus)").lineLimit(1);Text("Native · v0.5.0-dev")}.font(.caption).foregroundStyle(StudioPalette.muted).padding(.horizontal,16).padding(.vertical,8).background(StudioPalette.panel.opacity(0.75))
            }
        }.frame(minWidth:1120,minHeight:700).background(StudioPalette.canvas)
        .preferredColorScheme(.dark).tint(StudioPalette.cyan)
        .onDrop(of:[UTType.fileURL],isTargeted:$dropTargeted){s.acceptDroppedFiles($0)}
        .overlay { if dropTargeted { RoundedRectangle(cornerRadius:12).stroke(Color.accentColor,lineWidth:5).padding(8).allowsHitTesting(false) } }
        .task{await s.boot();while !Task.isCancelled {try? await Task.sleep(nanoseconds:5_000_000_000);if Task.isCancelled{break};if s.ready{await s.refreshPerformance()}}}
        .task { while !Task.isCancelled { if s.ready { await s.refreshRuntime() }; try? await Task.sleep(nanoseconds:1_000_000_000) } }
        .sheet(isPresented:$s.showSettings){SettingsPane(s:s)}
        .sheet(isPresented:$s.showPerformance){PerformancePane(s:s)}
        .sheet(isPresented:$s.showLibrary){LibraryPane(s:s)}
        .sheet(isPresented:$showCodeReviewDesign){AutoReviewExperiencePreview().frame(minWidth:1020,minHeight:650).environment(\.colorScheme,.light)}
    }
    var editorCurrentLine:Int {
        let parts=editorPosition.split(separator:" ")
        return parts.count>1 ? (Int(parts[1]) ?? 1) : 1
    }
    var sidebar:some View{
        VStack(alignment:.leading,spacing:10){
            HStack{Text("WORKSPACE").font(.system(size:10,weight:.bold,design:.rounded)).tracking(1.1).foregroundStyle(StudioPalette.muted);Spacer();Button{Task{await s.chooseWorkspace()}}label:{Image(systemName:"folder.badge.plus")}.buttonStyle(.bordered).tint(StudioPalette.cyan).help("Open project folder").disabled(!s.ready || s.locked)}
            HStack(spacing:8){Image(systemName:"folder.fill").foregroundStyle(StudioPalette.cyan);Text(s.workspace.isEmpty ? "No project" : URL(fileURLWithPath:s.workspace).lastPathComponent).font(.headline).foregroundStyle(StudioPalette.ink).lineLimit(1).help(s.workspace)}
            HStack{Button{let parent=(s.directory as NSString).deletingLastPathComponent;Task{await s.browse(parent.isEmpty ? "." : parent)}}label:{Image(systemName:"chevron.up")}.disabled(s.directory==".");Text(s.directory).font(.caption.monospaced()).lineLimit(1);Spacer();Button{Task{await s.browse(s.directory)}}label:{Image(systemName:"arrow.clockwise")}}
            ScrollView{LazyVStack(alignment:.leading,spacing:3){ForEach(s.entries){e in Button{Task{if e.dir{await s.browse(e.path)}else{await s.open(e.path)}}}label:{HStack(spacing:8){Image(systemName:e.dir ? "folder.fill" : "doc.text").foregroundStyle(e.dir ? StudioPalette.cyan : StudioPalette.muted);Text(e.name).lineLimit(1).foregroundStyle(StudioPalette.ink);Spacer(minLength:6);if e.path==s.path{Circle().fill(StudioPalette.cyan).frame(width:6,height:6)}}.padding(.horizontal,10).padding(.vertical,8).frame(maxWidth:.infinity,alignment:.leading).background(e.path==s.path ? StudioPalette.panelRaised : .clear,in:RoundedRectangle(cornerRadius:8)).contentShape(Rectangle())}.buttonStyle(.plain).disabled(s.running && !e.dir)}}}.padding(5).background(StudioPalette.panel.opacity(0.50),in:RoundedRectangle(cornerRadius:11))
            Divider()
            Button{Task{await s.showRecent()}}label:{Label("Conversations",systemImage:"clock.arrow.circlepath").frame(maxWidth:.infinity,alignment:.leading)}.buttonStyle(.plain).foregroundStyle(StudioPalette.muted).padding(.vertical,3).disabled(s.locked)
            Button{s.showLibrary=true}label:{Label("Model library",systemImage:"books.vertical").frame(maxWidth:.infinity,alignment:.leading)}.buttonStyle(.plain).foregroundStyle(StudioPalette.muted).padding(.vertical,3)
            Divider()
            Text("LOCAL MODEL LIBRARY").font(.system(size:10,weight:.bold,design:.rounded)).tracking(1.1).foregroundStyle(StudioPalette.muted)
            Text(s.root).font(.caption.monospaced()).lineLimit(2).textSelection(.enabled)
            Text("\(s.models.count) discovered models").font(.caption)
            if let m=s.models.first(where:{$0.id==s.model}){Text("\(m.kind) · \(byteLabel(m.bytes))").font(.caption).foregroundStyle(.secondary)}
            Toggle("Automatic model routing",isOn:$s.autoRoute).font(.caption).disabled(s.locked)
            Button("Open project…"){Task{await s.chooseWorkspace()}}.disabled(!s.ready || s.locked)
        }.padding(14).background(LinearGradient(colors:[StudioPalette.panel.opacity(0.97),StudioPalette.canvas.opacity(0.97)],startPoint:.topLeading,endPoint:.bottomTrailing))
    }
    var editorPane:some View{
        VStack(spacing:0){
            HStack{Image(systemName:"doc.text").foregroundStyle(StudioPalette.leatherAccent);Text(s.path.isEmpty ? "No file selected" : s.path).lineLimit(1).font(.system(.subheadline,design:.monospaced)).foregroundStyle(StudioPalette.leatherInk);if s.dirty{Circle().fill(Color.orange).frame(width:7,height:7).help("Unsaved edits")};Spacer();if editorFoldableLines.contains(editorCurrentLine){Button("Fold block"){editorFoldAtCursorRequest+=1}.buttonStyle(.bordered).tint(StudioPalette.leatherAccent).help("Collapse the block at the cursor")};if editorFoldedBlocks>0{Text("Expand blocks to edit").font(.caption2).foregroundStyle(StudioPalette.leatherMuted);Button("Expand all (\(editorFoldedBlocks))"){editorExpandAllRequest+=1}.buttonStyle(.bordered).tint(StudioPalette.leatherAccent)};if !s.path.isEmpty{Button{Task{await s.open(s.path,offset:s.page?.offset ?? 0)}}label:{Image(systemName:"arrow.clockwise")}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).help("Reload current page").disabled(s.opening || s.saving || s.running)};Button("Save"){Task{await s.save()}}.keyboardShortcut("s",modifiers:.command).buttonStyle(.borderedProminent).tint(StudioPalette.leatherAccent).disabled(!s.dirty || s.locked || s.opening || s.saving || editorFoldedBlocks>0)}.padding(10).background(StudioPalette.leatherRaised)
            Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(height:1)
            if s.page != nil{NativeEditor(text:$s.editor,selection:$s.selectedText,position:$editorPosition,foldedBlocks:$editorFoldedBlocks,foldableLines:$editorFoldableLines,expandAllRequest:$editorExpandAllRequest,foldAtCursorRequest:$editorFoldAtCursorRequest,path:s.path,editable:!s.opening && !s.saving && !s.running).frame(maxWidth:.infinity,maxHeight:.infinity)}else{VStack(spacing:14){Image(systemName:"doc.text.magnifyingglass").font(.system(size:44)).foregroundStyle(StudioPalette.leatherMuted);Text("Open a project file").font(.title2).foregroundStyle(StudioPalette.leatherInk);Text("Select a file in the project sidebar. Large text files open in editable pages without a total file-size cap.").foregroundStyle(StudioPalette.leatherMuted).multilineTextAlignment(.center).frame(maxWidth:300);Button("Open Project…"){Task{await s.chooseWorkspace()}}.tint(StudioPalette.leatherAccent)}.frame(maxWidth:.infinity,maxHeight:.infinity)}
            if let p=s.page{Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(height:1);HStack(spacing:8){Button{Task{await s.previous()}}label:{Image(systemName:"chevron.left")}.disabled(p.offset==0 || s.opening || s.saving || s.running);Button{Task{await s.next()}}label:{Image(systemName:"chevron.right")}.disabled(p.end>=p.size || s.opening || s.saving || s.running);Text("\(byteLabel(p.offset)) – \(byteLabel(p.end)) / \(byteLabel(p.size))").font(.caption.monospaced()).lineLimit(1);Spacer();TextField("Byte offset",text:$s.offsetInput).textFieldStyle(.roundedBorder).frame(width:94);Button("Go"){if let n=Int64(s.offsetInput),n>=0{Task{await s.open(s.path,offset:n,remember:true)}}}.disabled(s.opening || s.saving || s.running)}.padding(8);HStack{Text(editorPosition).font(.caption.monospaced()).foregroundStyle(StudioPalette.leatherMuted);Spacer();Text("Line numbers are relative to this page").font(.caption2).foregroundStyle(StudioPalette.leatherMuted)}.padding(.horizontal,10).padding(.bottom,5);Text(p.size>1048576 ? "Paged editing · save changes before navigating · Find operates within the current page" : "UTF-8 text · native Find (⌘F) · native Undo (⌘Z)").font(.caption2).foregroundStyle(StudioPalette.leatherMuted).padding(.bottom,6)}
        }.background(StudioPalette.leather).environment(\.colorScheme,.light)
    }
    var conversation:some View{
        VStack(spacing:0){
            HStack(spacing:10){Image(systemName:StudioMode(rawValue:s.mode)?.symbolName ?? "text.bubble").font(.system(size:15,weight:.semibold)).foregroundStyle(StudioPalette.leatherAccent);Text(s.mode=="chat" ? "Conversation" : s.mode=="agent" ? "Agent run" : "Coding assistant").font(.headline).foregroundStyle(StudioPalette.leatherInk);Spacer();Button{Task{await s.showRecent()}}label:{Image(systemName:"clock.arrow.circlepath")}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).help("Recent conversations").disabled(s.locked);Button{Task{await s.clearSession()}}label:{Image(systemName:"square.and.pencil")}.buttonStyle(.bordered).tint(StudioPalette.leatherAccent).help("New conversation").disabled(s.locked)}.padding(.horizontal,16).padding(.vertical,12).background(StudioPalette.leather.opacity(0.72));Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(height:1)
            ScrollViewReader{proxy in ScrollView{LazyVStack(alignment:.leading,spacing:14){if s.mode=="coding" && !s.proposals.isEmpty { codingReviewCards }; if s.currentMessages.isEmpty{VStack(alignment:.leading,spacing:8){Text(s.mode=="agent" ? "Delegate a development task" : s.mode=="coding" ? "Work with your code" : "What are you working on?").font(.title2.bold()).foregroundStyle(StudioPalette.leatherInk);Text(s.mode=="agent" ? "Enable the tools you need below. The agent can modify workspace files, run terminal commands, and access public web pages." : s.mode=="coding" ? "Ask about the selected text or current page, generate code, or troubleshoot errors." : "Ask a question, attach a source, or inspect a previous result.").foregroundStyle(StudioPalette.leatherMuted)}.padding(18).frame(maxWidth:.infinity,alignment:.leading).background(StudioPalette.leather,in:RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(StudioPalette.leatherLine.opacity(0.7),lineWidth:1))};ForEach(s.currentMessages){m in VStack(alignment:.leading,spacing:8){HStack{Label(m.role=="user" ? "You" : "Local model",systemImage:m.role=="user" ? "person.crop.circle" : "sparkles").font(.caption.bold()).foregroundStyle(m.role=="user" ? StudioPalette.leatherAccent : StudioPalette.leatherMuted);Spacer();Button{copyToClipboard(presentedMessageText(m.content,role:m.role))}label:{Image(systemName:"doc.on.doc")}.buttonStyle(.plain).foregroundStyle(StudioPalette.leatherMuted).help("Copy message")};if m.content.isEmpty{Text(m.role=="assistant" && s.running ? s.status : "…").foregroundStyle(StudioPalette.leatherMuted)}else{MarkdownMessageView(content:presentedMessageText(m.content,role:m.role))}}.padding(15).background(m.role=="user" ? LinearGradient(colors:[StudioPalette.leatherRaised,StudioPalette.leather],startPoint:.topLeading,endPoint:.bottomTrailing) : LinearGradient(colors:[StudioPalette.leatherRaised,StudioPalette.leather],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:13)).overlay(RoundedRectangle(cornerRadius:13).stroke(m.role=="user" ? StudioPalette.leatherAccent.opacity(0.24) : StudioPalette.leatherLine.opacity(0.64),lineWidth:1)).id(m.id)}}.padding(16)}.onAppear{if let last=s.currentMessages.last{DispatchQueue.main.async{proxy.scrollTo(last.id,anchor:.bottom)}}}.onChange(of:s.currentMessages.count){_ in if let last=s.currentMessages.last{DispatchQueue.main.async{proxy.scrollTo(last.id,anchor:.bottom)}}}.onChange(of:s.currentMessages.last?.content){_ in if let last=s.currentMessages.last{proxy.scrollTo(last.id,anchor:.bottom)}}.onChange(of:s.status){_ in if s.running,let last=s.currentMessages.last{proxy.scrollTo(last.id,anchor:.bottom)}}}.background(StudioPalette.leather)
            if s.mode=="agent"{VStack(alignment:.leading,spacing:7){HStack{Toggle(isOn:$s.allowWrite){Label("Write files",systemImage:"pencil")};Toggle(isOn:$s.allowTerminal){Label("Terminal",systemImage:"terminal")};Toggle(isOn:$s.allowWeb){Label("Web",systemImage:"globe")}};HStack{Toggle("Team",isOn:$s.team);Toggle("Apple plan",isOn:$s.applePlan);Spacer();Stepper("\(s.steps) steps",value:$s.steps,in:5...100)};Text("Terminal commands run with your macOS account privileges; enable only for trusted tasks.").font(.caption2).foregroundStyle(.secondary)}.font(.caption).padding(10).disabled(s.locked)}
            if s.mode=="coding" && s.page != nil{HStack{Text(s.selectedText.isEmpty ? "Context: current page excerpt" : "Context: selected text").font(.caption).foregroundStyle(.secondary);Spacer();Button("Copy code"){s.copyLastCode()}.disabled(!s.currentMessages.contains(where:{$0.role=="assistant"}) || s.running)}.padding(.horizontal,12)}
            if !s.attachments.isEmpty{ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(s.attachments){item in HStack(spacing:5){Image(systemName:"paperclip");Text(item.name).lineLimit(1);Text(byteLabel(item.size)).foregroundStyle(.secondary);Button{ s.removeAttachment(item.id) }label:{Image(systemName:"xmark.circle.fill")}.buttonStyle(.plain).help("Remove attachment")}.font(.caption).padding(.horizontal,8).padding(.vertical,5).background(Color.primary.opacity(0.06),in:Capsule())}}}.padding(.horizontal,10).padding(.bottom,5)}
            Divider();VStack(alignment:.trailing,spacing:8){ComposerInput(text:$s.prompt){if s.ready && !s.model.isEmpty && !s.prompt.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && !s.locked && !s.saving && !s.opening{Task{await s.send()}}}.frame(height:86).padding(7).background(StudioPalette.leatherRaised,in:RoundedRectangle(cornerRadius:11)).overlay(RoundedRectangle(cornerRadius:11).stroke(StudioPalette.leatherLine,lineWidth:1)).overlay(alignment:.topLeading){if s.prompt.isEmpty{Text("What are you working on?  Drop files to add them to context…").foregroundStyle(StudioPalette.leatherMuted.opacity(0.75)).padding(14).allowsHitTesting(false)}}.onDrop(of:[UTType.fileURL],isTargeted:nil){s.acceptDroppedFiles($0)};HStack{Button{Task{await s.attachFiles()}}label:{Label("Attach files",systemImage:"paperclip")}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).help("Attach text, code, Office documents, PDFs, or TIFF images").disabled(s.locked || !s.ready);Text(s.model.isEmpty ? "Choose a local model" : "Local inference").font(.caption).foregroundStyle(StudioPalette.leatherMuted);Spacer();if s.running{Button("Stop"){Task{await s.stop()}}.buttonStyle(.bordered).tint(.red)}else{Button{Task{await s.send()}}label:{Label("Send",systemImage:"arrow.up.circle.fill")}.buttonStyle(.borderedProminent).disabled(!s.ready || s.model.isEmpty || s.prompt.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || s.locked || s.saving || s.opening)}};if let summary=s.contextSummary { Text(summary).font(.caption2).foregroundStyle(StudioPalette.leatherMuted).lineLimit(1).frame(maxWidth:.infinity,alignment:.leading) }}.padding(13).background(StudioPalette.leatherRaised)
        }.background(StudioPalette.leather).environment(\.colorScheme,.light).sheet(isPresented:$s.showRecentConversations){RecentConversationsPane(s:s)}
    }
    var codingReviewCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.shield").foregroundStyle(StudioPalette.leatherAccent)
                Text("Review changes").font(.headline).foregroundStyle(StudioPalette.leatherInk)
                Spacer()
                Text("\(s.proposals.count) pending").font(.caption).foregroundStyle(StudioPalette.leatherMuted)
            }
            ForEach(Array(s.proposals.enumerated()), id: \.offset) { _, proposal in
                VStack(alignment: .leading, spacing: 8) {
                    Label(proposal["path"] as? String ?? "Proposed file change", systemImage: "doc.text")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(StudioPalette.leatherInk)
                    Text(proposal["diff"] as? String ?? "No diff preview available")
                        .font(.system(.caption, design: .monospaced)).foregroundStyle(StudioPalette.leatherMuted)
                        .textSelection(.enabled).lineLimit(12).frame(maxWidth: .infinity, alignment: .leading)
                    HStack {
                        Label("Source unchanged", systemImage: "lock.doc").font(.caption2).foregroundStyle(StudioPalette.leatherMuted)
                        Spacer()
                        Button("Apply reviewed change") { Task { await s.approve(proposal) } }
                            .buttonStyle(.borderedProminent).tint(StudioPalette.leatherAccent)
                            .disabled(s.locked || s.dirty)
                    }
                }.padding(12).background(StudioPalette.leatherRaised, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(StudioPalette.leatherLine, lineWidth: 1))
            }
        }.padding(14).background(StudioPalette.leather, in: RoundedRectangle(cornerRadius: 13))
    }

    var activityPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Agent run", systemImage: "sparkles").font(.headline).foregroundStyle(StudioPalette.ink)
                Spacer()
                Text(s.running ? "RUNNING" : (s.proposals.isEmpty ? "READY" : "REVIEW"))
                    .font(.system(size: 9, weight: .bold, design: .rounded)).tracking(0.8)
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(s.running ? StudioPalette.cyan.opacity(0.16) : StudioPalette.mint.opacity(0.14), in: Capsule())
                    .foregroundStyle(s.running ? StudioPalette.cyan : StudioPalette.mint)
            }
            VStack(alignment: .leading, spacing: 10) {
                Text(s.currentMessages.last(where: { $0.role == "user" })?.content ?? "Ready for a task")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(StudioPalette.ink).lineLimit(3)
                HStack(spacing: 6) {
                    Label("Project", systemImage: "folder").foregroundStyle(StudioPalette.cyan)
                    Text(s.workspace.isEmpty ? "No workspace" : URL(fileURLWithPath: s.workspace).lastPathComponent).lineLimit(1)
                    Spacer(minLength: 2)
                    Label(s.model.isEmpty ? "No model" : "Local model", systemImage: "cpu").foregroundStyle(StudioPalette.muted)
                }.font(.caption)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)], spacing: 7) {
                    permissionControl("Read", icon: "magnifyingglass", enabled: true, alwaysOn: true) {}
                    permissionControl("Write", icon: "pencil", enabled: s.allowWrite) { s.allowWrite.toggle() }
                    permissionControl("Terminal", icon: "terminal", enabled: s.allowTerminal) { s.allowTerminal.toggle() }
                    permissionControl("Web", icon: "globe", enabled: s.allowWeb) { s.allowWeb.toggle() }
                }
                if s.running {
                    ProgressView().tint(StudioPalette.cyan)
                    Text(s.status).font(.caption).foregroundStyle(StudioPalette.muted)
                }
                HStack(spacing: 5) {
                    Image(systemName: "list.number").foregroundStyle(StudioPalette.cyan)
                    Text("Step budget").foregroundStyle(StudioPalette.muted)
                    Spacer()
                    Text("\(s.steps)").monospacedDigit().foregroundStyle(StudioPalette.ink)
                }.font(.caption)
            }.padding(12).background(StudioPalette.panelRaised.opacity(0.72), in: RoundedRectangle(cornerRadius: 11))

            HStack {
                Text("ACTIVITY & CHANGES").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.1).foregroundStyle(StudioPalette.muted)
                Spacer()
                Text("\(s.activity.count) events").font(.caption2).foregroundStyle(StudioPalette.muted)
            }
            if s.activity.isEmpty && s.proposals.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    Image(systemName: "point.3.connected.trianglepath.dotted").foregroundStyle(StudioPalette.cyan)
                    Text("Run steps, tool results, and file changes appear here.").foregroundStyle(StudioPalette.muted).font(.caption)
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(s.activity.enumerated()), id: \.offset) { index, log in
                        HStack(alignment: .top, spacing: 9) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(StudioPalette.mint).padding(.top, 1)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Event \(index + 1)").font(.caption2.weight(.semibold)).foregroundStyle(StudioPalette.muted)
                                Text(log).font(.caption.monospaced()).foregroundStyle(StudioPalette.ink).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }.padding(9).background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 9))
                    }
                    ForEach(Array(s.proposals.enumerated()), id: \.offset) { _, proposal in
                        VStack(alignment: .leading, spacing: 8) {
                            Label(proposal["path"] as? String ?? "Proposal", systemImage: "doc.badge.gearshape").font(.subheadline.weight(.semibold)).foregroundStyle(StudioPalette.ink)
                            Text(proposal["diff"] as? String ?? "").font(.caption.monospaced()).foregroundStyle(StudioPalette.muted).textSelection(.enabled).lineLimit(10)
                            Button("Apply reviewed change") { Task { await s.approve(proposal) } }.buttonStyle(.borderedProminent).disabled(s.locked || s.dirty)
                        }.padding(10).background(StudioPalette.panelRaised, in: RoundedRectangle(cornerRadius: 9))
                    }
                }
            }
            if s.running {
                Button { Task { await s.stop() } } label: { Label("Stop run", systemImage: "stop.fill") }
                    .buttonStyle(.bordered).tint(.red).frame(maxWidth: .infinity, alignment: .trailing)
            }
            Spacer(minLength: 0)
        }.padding(14).background(StudioPalette.panel.opacity(0.80))
    }

    func permissionControl(_ title: String, icon: String, enabled: Bool, alwaysOn: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 10, weight: .semibold)).frame(width: 13)
                Text(title).font(.system(size: 10, weight: .semibold))
                Spacer(minLength: 2)
                Text(alwaysOn ? "ON" : (enabled ? "ON" : "OFF"))
                    .font(.system(size: 8, weight: .bold, design: .rounded)).tracking(0.4)
                    .padding(.horizontal, 5).padding(.vertical, 3)
                    .background(enabled ? StudioPalette.mint.opacity(0.19) : StudioPalette.canvas.opacity(0.85), in: Capsule())
            }
            .foregroundStyle(enabled ? StudioPalette.mint : StudioPalette.muted)
            .padding(.horizontal, 9).frame(maxWidth: .infinity, minHeight: 30)
            .background(enabled ? StudioPalette.mint.opacity(0.09) : StudioPalette.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(enabled ? StudioPalette.mint.opacity(0.24) : StudioPalette.panelLine.opacity(0.55), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(alwaysOn || s.locked)
        .accessibilityLabel("\(title) access")
        .accessibilityValue(alwaysOn ? "Always on" : (enabled ? "On" : "Off"))
        .help(alwaysOn ? "Read access is always available" : "Toggle \(title) access for the next agent run")
    }

}

@MainActor final class NativeBrowserSession: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var address = ""
    @Published var pageTitle = "New page"
    @Published var loading = false
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var hasNavigated = false
    @Published var message = "A private browser session is ready."
    let webView: WKWebView

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        address = ""
    }
    func navigate() {
        let raw = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return }
        let candidate = raw.contains("://") ? raw : "https://" + raw
        guard let url = URL(string: candidate), ["https", "http"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else {
            message = "Enter a valid web address beginning with https:// or http://."
            return
        }
        message = "Loading page…"
        hasNavigated = true
        webView.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30))
    }
    func goBack() { if webView.canGoBack { webView.goBack() } }
    func goForward() { if webView.canGoForward { webView.goForward() } }
    func reload() { if hasNavigated { webView.reload() } }
    func stopLoading() { webView.stopLoading(); loading = false; message = "Page load stopped."; syncNavigation() }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        loading = true; pageTitle = "Loading page…"; syncNavigation()
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loading = false; address = webView.url?.absoluteString ?? address; pageTitle = webView.title?.isEmpty == false ? webView.title! : (webView.url?.host ?? "Web page"); message = "Page loaded in this private session."; syncNavigation()
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail(error) }
    private func fail(_ error: Error) { loading = false; pageTitle = "Page unavailable"; message = error.localizedDescription; syncNavigation() }
    private func syncNavigation() { canGoBack = webView.canGoBack; canGoForward = webView.canGoForward }
}

private struct BrowserWebSurface: NSViewRepresentable {
    @ObservedObject var session: NativeBrowserSession
    func makeNSView(context: Context) -> WKWebView { session.webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

@MainActor struct NativeBrowserWorkspace: View {
    @StateObject private var browser = NativeBrowserSession()
    @State private var task = ""
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:9) {
                Button { browser.goBack() } label: { Image(systemName:"chevron.left") }.disabled(!browser.canGoBack).help("Back")
                Button { browser.goForward() } label: { Image(systemName:"chevron.right") }.disabled(!browser.canGoForward).help("Forward")
                Button { if browser.loading { browser.stopLoading() } else { browser.reload() } } label: { Image(systemName:browser.loading ? "xmark" : "arrow.clockwise") }.help(browser.loading ? "Stop loading" : "Reload")
                HStack(spacing:8) {
                    Image(systemName:"lock.fill").font(.system(size:10,weight:.semibold)).foregroundStyle(StudioPalette.leatherAccent)
                    TextField("Enter a web address",text:$browser.address,prompt:Text("Enter a web address").foregroundColor(StudioPalette.leatherMuted)).textFieldStyle(.plain).font(.system(size:12)).foregroundStyle(StudioPalette.leatherInk).tint(StudioPalette.leatherAccent).onSubmit{browser.navigate()}
                    Button { browser.navigate() } label: { Image(systemName:"arrow.right.circle.fill").font(.system(size:17)).foregroundStyle(StudioPalette.leatherAccent) }.buttonStyle(.plain).help("Open address")
                }.padding(.horizontal,11).frame(height:34).background(StudioPalette.leatherRaised,in:Capsule()).overlay(Capsule().stroke(StudioPalette.leatherLine.opacity(0.7),lineWidth:1))
                Label("PRIVATE",systemImage:"circle.dotted").font(.system(size:9,weight:.bold,design:.rounded)).tracking(0.6).foregroundStyle(StudioPalette.leatherAccent).padding(.horizontal,9).padding(.vertical,7).background(StudioPalette.leatherRaised,in:Capsule())
            }.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).padding(.horizontal,14).padding(.vertical,10).background(StudioPalette.leather)
            Rectangle().fill(StudioPalette.leatherLine.opacity(0.7)).frame(height:1)
            HStack(spacing:0) {
                ZStack {
                    BrowserWebSurface(session:browser).background(.white)
                    if !browser.hasNavigated {
                        VStack(spacing:12) {
                            Image(systemName:"globe.americas.fill").font(.system(size:29,weight:.light)).foregroundStyle(StudioPalette.leatherAccent.opacity(0.72))
                            Text("A quieter place to explore").font(.system(size:19,weight:.medium,design:.serif)).foregroundStyle(StudioPalette.leatherInk)
                            Text("Open a page to begin. This session keeps its browsing data temporary.").font(.system(size:11)).foregroundStyle(StudioPalette.leatherMuted)
                            HStack(spacing:7){Image(systemName:"sparkle");Text("Page-aware automation · planned")}.font(.system(size:10,weight:.medium)).foregroundStyle(StudioPalette.leatherAccent).padding(.top,8)
                        }.frame(maxWidth:.infinity,maxHeight:.infinity).background(StudioPalette.leatherRaised).allowsHitTesting(false)
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                Rectangle().fill(StudioPalette.leatherLine.opacity(0.7)).frame(width:1)
                automationRail.frame(width:282)
            }
            HStack(spacing:10) {
                Image(systemName:"sparkles").foregroundStyle(StudioPalette.leatherAccent)
                TextField("Ask the browser agent to inspect this page…",text:$task,prompt:Text("Ask the browser agent to inspect this page…").foregroundColor(StudioPalette.leatherMuted)).textFieldStyle(.plain).font(.system(size:11)).foregroundStyle(StudioPalette.leatherInk).disabled(true)
                Text("Agent automation is not connected yet").font(.system(size:9)).foregroundStyle(StudioPalette.leatherMuted)
            }.padding(.horizontal,14).frame(height:43).background(StudioPalette.leather)
        }.background(StudioPalette.leather).clipShape(RoundedRectangle(cornerRadius:13)).overlay(RoundedRectangle(cornerRadius:13).stroke(StudioPalette.leatherLine.opacity(0.75),lineWidth:1))
    }
    var automationRail: some View {
        VStack(alignment:.leading,spacing:0) {
            VStack(alignment:.leading,spacing:5) {
                Text("BROWSER AGENT").font(.system(size:9,weight:.bold,design:.rounded)).tracking(1).foregroundStyle(StudioPalette.leatherMuted)
                Text(browser.hasNavigated ? browser.pageTitle : "Ready when you are").font(.system(size:13,weight:.semibold)).foregroundStyle(StudioPalette.leatherInk).lineLimit(2)
                Text(browser.message).font(.system(size:10)).foregroundStyle(StudioPalette.leatherMuted).lineLimit(3)
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading)
            Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(height:1)
            VStack(alignment:.leading,spacing:12) {
                HStack(spacing:9) {
                    ZStack { Circle().stroke(StudioPalette.leatherAccent.opacity(0.18),lineWidth:2); Circle().trim(from:0,to:browser.loading ? 0.64 : 1).stroke(StudioPalette.leatherAccent,lineWidth:2).rotationEffect(.degrees(-90)); Image(systemName:browser.loading ? "arrow.trianglehead.2.clockwise.rotate.90" : "checkmark").font(.system(size:9,weight:.bold)).foregroundStyle(StudioPalette.leatherAccent) }.frame(width:34,height:34)
                    VStack(alignment:.leading,spacing:3){Text(browser.loading ? "Opening page" : "Browser standing by").font(.system(size:10,weight:.semibold)).foregroundStyle(StudioPalette.leatherInk);Text(browser.loading ? "Navigation in progress" : "No automation running").font(.system(size:9)).foregroundStyle(StudioPalette.leatherMuted)}
                }
                HStack(spacing:4){ForEach(0..<4,id:\.self){index in Capsule().fill(index == 0 && browser.loading ? StudioPalette.leatherAccent : StudioPalette.leatherLine.opacity(0.65)).frame(height:3)}}
                HStack{Text("OPEN");Spacer();Text("INSPECT");Spacer();Text("CAPTURE");Spacer();Text("RETURN")}.font(.system(size:7,weight:.bold,design:.rounded)).foregroundStyle(StudioPalette.leatherMuted)
            }.padding(15)
            Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(height:1)
            VStack(alignment:.leading,spacing:10) {
                Text("SESSION").font(.system(size:9,weight:.bold,design:.rounded)).tracking(1).foregroundStyle(StudioPalette.leatherMuted)
                Label("Cookies clear when the app closes",systemImage:"hand.raised").font(.system(size:9)).foregroundStyle(StudioPalette.leatherInk)
                Label("Page access stays visible here",systemImage:"eye").font(.system(size:9)).foregroundStyle(StudioPalette.leatherInk)
            }.padding(15)
            Spacer(minLength:0)
            VStack(spacing:7) {
                HStack(spacing:7){Image(systemName:"pause.fill");Text("Pause")}.font(.system(size:10,weight:.semibold)).foregroundStyle(StudioPalette.leatherMuted).frame(maxWidth:.infinity,minHeight:30).background(StudioPalette.leatherRaised,in:RoundedRectangle(cornerRadius:7)).overlay(RoundedRectangle(cornerRadius:7).stroke(StudioPalette.leatherLine.opacity(0.7),lineWidth:1)).opacity(0.5)
                Text("Automation controls appear when an agent run is connected.").font(.system(size:9)).foregroundStyle(StudioPalette.leatherMuted).multilineTextAlignment(.center)
            }.padding(12)
        }.background(StudioPalette.leather)
    }
}

private struct ReviewSparkle: View {
    @State private var lit=false
    var body: some View {
        Image(systemName:"sparkle")
            .font(.system(size:8,weight:.light))
            .foregroundStyle(StudioPalette.leatherAccent.opacity(lit ? 0.88 : 0.42))
            .scaleEffect(lit ? 1 : 0.78)
            .frame(width:10,height:10)
            .onAppear { withAnimation(.easeInOut(duration:1.65).repeatForever(autoreverses:true)){lit=true} }
            .accessibilityLabel("Suggestion available")
    }
}

private struct AutoReviewExperiencePreview: View {
    @Environment(\.dismiss) private var dismiss
    @State private var paused=false
    private let rows:[(Int,String,Bool)] = [
        (119,"# Preserve exact source offsets for follow-up reads.",false),
        (120,"start = max(0, start)",false),
        (121,"end = min(source.size, end)",false),
        (122,"data = source.read(start, end)",false),
        (123,"return SourceRange(",false),
        (124,"content=data.decode(\"utf-8\", errors=\"replace\"),",true),
        (125,"offset=start,",false),
        (126,"end=start + len(data),",false),
        (127,"complete=(start == 0 and end == source.size),",false)
    ]
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:10) {
                Image(systemName:"sparkle.magnifyingglass").foregroundStyle(StudioPalette.leatherAccent)
                VStack(alignment:.leading,spacing:1){Text("Automatic code review").font(.system(size:15,weight:.semibold));Text("Ideas appear beside the code they refer to").font(.system(size:10)).foregroundStyle(StudioPalette.leatherMuted)}
                Spacer()
                HStack(spacing:6){Circle().fill(paused ? StudioPalette.leatherMuted : StudioPalette.leatherAccent).frame(width:6,height:6);Text(paused ? "PAUSED" : "WATCHING").font(.system(size:9,weight:.bold,design:.rounded)).tracking(0.8)}.foregroundStyle(StudioPalette.leatherMuted)
                Button{paused.toggle()}label:{Image(systemName:paused ? "play.fill" : "pause.fill")}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).help(paused ? "Resume automatic review" : "Pause automatic review")
                Button("Done"){dismiss()}.keyboardShortcut(.cancelAction).buttonStyle(.borderedProminent).tint(StudioPalette.leatherAccent)
            }.padding(.horizontal,18).padding(.vertical,13).background(StudioPalette.leatherRaised)
            Rectangle().fill(StudioPalette.leatherLine.opacity(0.7)).frame(height:1)
            HStack(spacing:0) {
                VStack(alignment:.leading,spacing:12) {
                    HStack{Text("PROJECT FILES").font(.system(size:9,weight:.bold,design:.rounded)).tracking(1).foregroundStyle(StudioPalette.leatherMuted);Spacer();Text("2 ideas").font(.system(size:9)).foregroundStyle(StudioPalette.leatherMuted)}
                    reviewFile("source_windows.py",detail:"1 suggestion",active:true)
                    reviewFile("studio.py",detail:"1 suggestion",active:false)
                    reviewFile("test_source_windows.py",detail:"No suggestions",active:false,quiet:true)
                    Spacer()
                    Text("Suggestions follow the current file revision.").font(.system(size:9)).foregroundStyle(StudioPalette.leatherMuted).fixedSize(horizontal:false,vertical:true)
                }.padding(14).frame(minWidth:205,idealWidth:205,maxWidth:205,maxHeight:.infinity,alignment:.topLeading).background(StudioPalette.leather)
                Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(width:1)
                VStack(spacing:0) {
                    HStack(spacing:8){Image(systemName:"doc.text").foregroundStyle(StudioPalette.leatherAccent);Text("source_windows.py").font(.system(size:11,weight:.semibold,design:.monospaced)).foregroundStyle(StudioPalette.leatherInk);ReviewSparkle();Spacer();Text("SAVED · REVISION 18").font(.system(size:8,weight:.bold,design:.rounded)).tracking(0.5).foregroundStyle(StudioPalette.leatherMuted)}.padding(.horizontal,15).frame(height:39).background(StudioPalette.leatherRaised)
                    Rectangle().fill(StudioPalette.leatherLine.opacity(0.55)).frame(height:1)
                    VStack(alignment:.leading,spacing:0){
                        ForEach(rows,id:\.0){line,code,issue in
                            HStack(spacing:0){
                                Text(String(line)).font(.system(size:10,design:.monospaced)).foregroundStyle(StudioPalette.leatherMuted).frame(width:45,alignment:.trailing)
                                if issue { ReviewSparkle().padding(.leading,6).padding(.trailing,4) } else { Color.clear.frame(width:20) }
                                Text(code).font(.system(size:11,design:.monospaced)).foregroundStyle(StudioPalette.leatherInk)
                                Spacer(minLength:0)
                            }.padding(.vertical,4).padding(.trailing,7).background(issue ? StudioPalette.leatherAccent.opacity(0.075) : .clear)
                        }
                        Spacer(minLength:0)
                    }.padding(.vertical,12).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading).background(Color(nsColor:StudioPalette.editorBackground))
                    HStack{Text("Ln 124, Col 42");Spacer();Text("UTF-8 · Python");Text("Review is read-only")}.font(.system(size:9,design:.monospaced)).foregroundStyle(StudioPalette.leatherMuted).padding(.horizontal,12).frame(height:27).background(StudioPalette.leatherRaised)
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                Rectangle().fill(StudioPalette.leatherLine.opacity(0.65)).frame(width:1)
                suggestionInspector.frame(width:310)
            }
            HStack(spacing:8){Image(systemName:"info.circle").foregroundStyle(StudioPalette.leatherAccent);Text("Illustrative suggestion · source file is unchanged until you review and apply a diff.").font(.system(size:9)).foregroundStyle(StudioPalette.leatherMuted);Spacer();Text("DESIGN PREVIEW").font(.system(size:8,weight:.bold,design:.rounded)).tracking(0.7).foregroundStyle(StudioPalette.leatherMuted)}.padding(.horizontal,14).frame(height:33).background(StudioPalette.leatherRaised)
        }.background(StudioPalette.leather).clipShape(RoundedRectangle(cornerRadius:12)).overlay(RoundedRectangle(cornerRadius:12).stroke(StudioPalette.leatherLine,lineWidth:1))
    }
    @ViewBuilder private func reviewFile(_ name:String,detail:String,active:Bool,quiet:Bool=false)->some View {
        HStack(alignment:.top,spacing:7){VStack(alignment:.leading,spacing:3){HStack(spacing:4){if !quiet{ReviewSparkle()};Text(name).font(.system(size:10,weight:active ? .semibold : .regular,design:.monospaced)).foregroundStyle(StudioPalette.leatherInk).lineLimit(1)};Text(detail).font(.system(size:8)).foregroundStyle(StudioPalette.leatherMuted)}}
            .padding(.horizontal,9).padding(.vertical,8).frame(maxWidth:.infinity,alignment:.leading).background(active ? StudioPalette.leatherRaised : .clear,in:RoundedRectangle(cornerRadius:8))
    }
    private var suggestionInspector: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack(spacing:8){ReviewSparkle();Text("SUGGESTION").font(.system(size:9,weight:.bold,design:.rounded)).tracking(0.9).foregroundStyle(StudioPalette.leatherMuted);Spacer();Text("1 of 2").font(.system(size:9,design:.monospaced)).foregroundStyle(StudioPalette.leatherMuted)}
            HStack(spacing:5){Image(systemName:"exclamationmark.triangle.fill").font(.system(size:9));Text("POTENTIAL BUG").font(.system(size:8,weight:.bold,design:.rounded)).tracking(0.5)}.foregroundStyle(Color(red:0.64,green:0.39,blue:0.12)).padding(.horizontal,8).padding(.vertical,5).background(Color(red:0.98,green:0.94,blue:0.84),in:Capsule())
            Text("Preserve source offsets when decoding invalid UTF-8").font(.system(size:14,weight:.semibold)).foregroundStyle(StudioPalette.leatherInk).fixedSize(horizontal:false,vertical:true)
            Text("Replacement characters can change the decoded text length. If callers rely on byte offsets, this may shift the reported end position.").font(.system(size:10)).lineSpacing(3).foregroundStyle(StudioPalette.leatherMuted).fixedSize(horizontal:false,vertical:true)
            VStack(alignment:.leading,spacing:7){Label("Why it surfaced",systemImage:"sparkle.magnifyingglass").font(.system(size:9,weight:.semibold)).foregroundStyle(StudioPalette.leatherInk);Text("The file records byte-based boundaries, while this line decodes a range with replacement behavior.").font(.system(size:9)).lineSpacing(2).foregroundStyle(StudioPalette.leatherMuted)}.padding(10).frame(maxWidth:.infinity,alignment:.leading).background(StudioPalette.leatherRaised,in:RoundedRectangle(cornerRadius:8))
            VStack(spacing:7){Button{ }label:{Label("Review suggested diff",systemImage:"arrow.left.arrow.right").frame(maxWidth:.infinity)}.buttonStyle(.borderedProminent).tint(StudioPalette.leatherAccent).disabled(true);HStack(spacing:7){Button("Ask why"){}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).disabled(true);Button("Dismiss"){}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).disabled(true);Spacer();Button{}label:{Image(systemName:"arrow.right")}.buttonStyle(.bordered).tint(StudioPalette.leatherMuted).help("Next suggestion").disabled(true)}}
            Spacer(minLength:0)
            HStack(spacing:5){Image(systemName:"lock.doc");Text("No edits made").font(.system(size:9))}.foregroundStyle(StudioPalette.leatherMuted)
        }.padding(14).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading).background(StudioPalette.leather)
    }
}

@MainActor struct RecentConversationsPane: View {
    @ObservedObject var s: Studio
    var body: some View {
        VStack(alignment:.leading,spacing:12){HStack{Text("Recent conversations").font(.title2.bold());Spacer();Button("Done"){s.showRecentConversations=false}};Text("Saved conversations for this project").font(.caption).foregroundStyle(.secondary);List(s.recentConversations){item in Button{Task{await s.openConversation(item)}}label:{VStack(alignment:.leading,spacing:4){HStack{Text(item.title).font(.headline).lineLimit(2);Spacer();Text(item.mode.capitalized).font(.caption).foregroundStyle(.secondary)};Text(item.preview).font(.caption).foregroundStyle(.secondary).lineLimit(2)}}.buttonStyle(.plain).disabled(s.locked)}}.padding(18).frame(minWidth:480,minHeight:360)
    }
}

@MainActor struct LibraryPane: View {
    @ObservedObject var s: Studio
    @State private var category = "All"
    @State private var query = ""
    var categories: [String] { ["All"] + Array(Set(s.library.map{$0.group})).sorted() }
    var filtered: [LibraryItem] { s.library.filter{ (category == "All" || $0.group == category) && (query.isEmpty || ($0.name+" "+$0.repo+" "+$0.runtime).localizedCaseInsensitiveContains(query)) } }
    var body: some View {
        VStack(alignment:.leading, spacing:12) {
            HStack { Text("Model Library").font(.title2.bold()); Spacer(); Button("Rescan"){Task{await s.scan()}}.disabled(s.locked); Button("Done"){s.showLibrary=false}.keyboardShortcut(.cancelAction) }
            Text(s.root).font(.system(.caption,design:.monospaced)).textSelection(.enabled)
            Text("Chat models can be selected in the main toolbar. Specialist entries are a local inventory, not runnable integrations. File presence does not verify the complete download or runtime compatibility.").font(.caption).foregroundStyle(.secondary)
            HStack { TextField("Search packages or runtimes",text:$query).textFieldStyle(.roundedBorder); Picker("Category",selection:$category){ForEach(categories,id:\.self){Text($0).tag($0)}}.frame(width:210) }
            ScrollView { LazyVStack(alignment:.leading,spacing:0) {
                ForEach(filtered) { item in
                    VStack(alignment:.leading,spacing:5) {
                        HStack { Text(item.name).font(.headline); Spacer(); Text(item.state).font(.caption).foregroundStyle(item.state == "Not detected" ? Color.secondary : Color.accentColor) }
                        HStack { Text(item.group.uppercased()+" · "+item.runtime).font(.caption); Spacer(); Text(byteLabel(item.bytes)+" · \(item.files) weight files").font(.caption.monospaced()) }
                        if let expected=item.expected { Text("\(item.present) / \(expected) manifest files present").font(.caption2).foregroundStyle(.secondary) }
                        Text(item.repo+" · "+item.path).font(.caption2).foregroundStyle(.secondary).textSelection(.enabled).lineLimit(2)
                    }.padding(.vertical,9); Divider()
                }
            }}
            Text("\(filtered.count) packages · local filesystem scan only").font(.caption).foregroundStyle(.secondary)
        }.padding(22).frame(width:850,height:620)
    }
}
@MainActor struct SettingsPane: View {
    @ObservedObject var s: Studio

    @State private var root = ""
    @State private var endpoint = ""
    @State private var llama = ""
    @State private var mlx = ""
    @State private var context = "8192"
    @State private var gpu = "99"
    @State private var tokens = "2048"
    @State private var temperature = "0.35"
    @State private var temperatureMode = "auto"
    @State private var idle = "0"
    @State private var startup = "900"

    @State private var settingsSection = "Models & runtime"
    private let settingsSections: [(String, String)] = [
        ("Models & runtime", "cpu"), ("Generation", "slider.horizontal.3"),
        ("Storage", "externaldrive"), ("Privacy & tools", "lock.shield"), ("Diagnostics", "waveform.path.ecg")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: "gearshape.2.fill").foregroundStyle(StudioPalette.cyan)
                Text("Studio Settings").font(.title2.bold()).foregroundStyle(StudioPalette.ink)
                Spacer()
                Text("Preferences apply to this Mac").font(.caption).foregroundStyle(StudioPalette.muted)
            }.padding(.horizontal, 20).padding(.vertical, 16)
            Rectangle().fill(StudioPalette.panelLine.opacity(0.7)).frame(height: 1)
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(settingsSections, id: \.0) { name, icon in
                        Button { settingsSection = name } label: {
                            Label(name, systemImage: icon).font(.system(size: 12, weight: settingsSection == name ? .semibold : .regular))
                                .foregroundStyle(settingsSection == name ? StudioPalette.ink : StudioPalette.muted)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.vertical, 9)
                                .background(settingsSection == name ? StudioPalette.panelRaised : .clear, in: RoundedRectangle(cornerRadius: 8))
                        }.buttonStyle(.plain)
                    }
                    Spacer()
                    Label("\(s.models.count) local models", systemImage: "circle.grid.2x2.fill").font(.caption2).foregroundStyle(StudioPalette.muted).padding(8)
                }.padding(12).frame(width: 176).background(StudioPalette.canvas.opacity(0.52))
                Rectangle().fill(StudioPalette.panelLine.opacity(0.55)).frame(width: 1)
                ScrollView {
                    VStack(alignment: .leading, spacing: 15) {
                        settingsContent
                    }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
                }.frame(maxWidth: .infinity, maxHeight: .infinity).background(StudioPalette.canvas.opacity(0.24))
            }
            Rectangle().fill(StudioPalette.panelLine.opacity(0.7)).frame(height: 1)
            HStack {
                Text("Apple Intelligence: \(s.appleStatus)").font(.caption).foregroundStyle(StudioPalette.muted).lineLimit(1)
                Spacer()
                Button("Cancel") { s.showSettings = false }
                Button("Save settings", action: saveSettings).buttonStyle(.borderedProminent).tint(StudioPalette.cyan).disabled(s.locked)
            }.padding(14).background(StudioPalette.panel)
        }.frame(width: 780, height: 590).background(StudioPalette.canvas).preferredColorScheme(.dark)
            .onAppear { loadSettings() }
    }

    @ViewBuilder private var settingsContent: some View {
        switch settingsSection {
        case "Models & runtime":
            settingsHeading("Models & runtime", detail: "Local model inventory and runtime connection settings.", icon: "cpu")
            HStack(spacing: 10) {
                readinessCard(title: "Chat models", value: "\(s.models.count) discovered", icon: "checkmark.circle.fill", accent: StudioPalette.mint)
                readinessCard(title: "Selected model", value: s.models.first(where: { $0.id == s.model })?.name ?? "None selected", icon: "circle.lefthalf.filled", accent: StudioPalette.cyan)
            }
            settingsCard(title: "Local model library", icon: "folder") {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Model library", text: $root)
                    Button { chooseModelDirectory() } label: { Label("Choose model directory…", systemImage: "folder.badge.gearshape") }
                    Text("\(s.root) · local inventory").font(.caption2.monospaced()).foregroundStyle(StudioPalette.muted).textSelection(.enabled)
                }
            }
            settingsCard(title: "Runtime connection", icon: "cable.connector") {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Local API endpoint", text: $endpoint)
                    TextField("llama-server path (optional)", text: $llama)
                    TextField("MLX server path (optional)", text: $mlx)
                }
            }
        case "Generation":
            settingsHeading("Generation", detail: "Context allocation, response limits, sampling, and idle behavior.", icon: "slider.horizontal.3")
            settingsCard(title: "Token limits", icon: "text.alignleft") {
                VStack(alignment: .leading, spacing: 9) {
                    settingField("Context tokens", value: $context, icon: "rectangle.expand.vertical")
                    settingField("Max response tokens", value: $tokens, icon: "text.bubble")
                    settingField("Temperature", value: $temperature, icon: "thermometer.medium")
                    Picker("Temperature control", selection: $temperatureMode) {
                        Text("Automatic by task").tag("auto")
                        Text("Manual value").tag("manual")
                    }.pickerStyle(.segmented)
                    Text(temperatureMode == "auto" ? "Uses lower sampling for coding and document analysis, with a modestly higher value for creative requests." : "Uses the temperature value above for every request.").font(.caption).foregroundStyle(StudioPalette.muted)
                    settingField("Idle unload seconds", value: $idle, icon: "moon.zzz")
                    settingField("Model startup timeout", value: $startup, icon: "clock")
                    settingField("GPU layers", value: $gpu, icon: "square.3.layers.3d")
                }
            }
            Text("Values are saved using the existing runtime settings flow.").font(.caption).foregroundStyle(StudioPalette.muted)
        case "Storage":
            settingsHeading("Storage", detail: "Current local locations and inventory overview.", icon: "externaldrive")
            settingsCard(title: "Model library location", icon: "folder") {
                Text(s.root).font(.caption.monospaced()).textSelection(.enabled).foregroundStyle(StudioPalette.ink)
                Text("\(s.models.count) chat models discovered").font(.caption).foregroundStyle(StudioPalette.muted)
            }
            settingsCard(title: "Project workspace", icon: "square.stack.3d.up") {
                Text(s.workspace.isEmpty ? "No project selected" : s.workspace).font(.caption.monospaced()).textSelection(.enabled).foregroundStyle(StudioPalette.ink)
                Text("Conversations and files remain in their current project locations.").font(.caption).foregroundStyle(StudioPalette.muted)
            }
            settingsCard(title: "Remote and external folder access", icon: "externaldrive.badge.checkmark") {
                VStack(alignment:.leading,spacing:9) {
                    Text("Remember folders selected in the macOS picker across launches. System Privacy & Security permissions still apply.").font(.caption).foregroundStyle(StudioPalette.muted)
                    Button { s.addPersistentFolderAccess() } label: { Label("Remember a folder…",systemImage:"folder.badge.plus") }.buttonStyle(.bordered)
                    if s.persistentFolderBookmarks.isEmpty {
                        Text("No folders remembered yet.").font(.caption).foregroundStyle(StudioPalette.muted)
                    } else {
                        ForEach(s.persistentFolderBookmarks) { item in
                            HStack(alignment:.top,spacing:8) {
                                Image(systemName:"externaldrive.fill").foregroundStyle(StudioPalette.cyan).padding(.top,2)
                                VStack(alignment:.leading,spacing:3) {
                                    Text(URL(fileURLWithPath:item.path).lastPathComponent).font(.caption.weight(.semibold)).foregroundStyle(StudioPalette.ink)
                                    Text(item.path).font(.caption2.monospaced()).foregroundStyle(StudioPalette.muted).textSelection(.enabled).lineLimit(2)
                                    Text(s.folderAccessStatus[item.path] ?? "Remembered for future sessions").font(.caption2).foregroundStyle(StudioPalette.muted)
                                }
                                Spacer(minLength:4)
                                Button("Remove",role:.destructive) { s.removePersistentFolderAccess(item) }.buttonStyle(.borderless)
                            }.padding(8).background(StudioPalette.panelRaised.opacity(0.35),in:RoundedRectangle(cornerRadius:8))
                        }
                    }
                }
            }
        case "Privacy & tools":
            settingsHeading("Privacy & tools", detail: "Agent authority is shown in the run composer and applies to the active task.", icon: "lock.shield")
            settingsCard(title: "Current run permissions", icon: "checkmark.shield") {
                Label("Read project files · always available", systemImage: "magnifyingglass")
                Label("Write files · \(s.allowWrite ? "enabled" : "off")", systemImage: "pencil")
                Label("Terminal · \(s.allowTerminal ? "enabled" : "off")", systemImage: "terminal")
                Label("Public web · \(s.allowWeb ? "enabled" : "off")", systemImage: "globe")
                Text("Change permissions in the Agent composer before starting a task.").font(.caption).foregroundStyle(StudioPalette.muted)
            }
        default:
            settingsHeading("Diagnostics", detail: "Current engine readiness and runtime feedback.", icon: "waveform.path.ecg")
            readinessCard(title: "Engine", value: s.ready ? "Ready" : s.status, icon: s.ready ? "checkmark.circle.fill" : "clock", accent: s.ready ? StudioPalette.mint : StudioPalette.cyan)
            settingsCard(title: "Runtime status", icon: "waveform.path") {
                Text(s.runtimeFeedback["message"] as? String ?? s.status).font(.subheadline).foregroundStyle(StudioPalette.ink)
                Text(s.runtimeFeedback["metal_status"] as? String ?? "Device details appear when reported by the runtime.").font(.caption).foregroundStyle(StudioPalette.muted)
                if let log = (s.runtimeFeedback["log"] as? [String])?.last { Text(log).font(.caption2.monospaced()).foregroundStyle(StudioPalette.muted).textSelection(.enabled) }
            }
        }
    }

    private func settingsHeading(_ title: String, detail: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon).font(.title3.bold()).foregroundStyle(StudioPalette.ink)
            Text(detail).font(.caption).foregroundStyle(StudioPalette.muted)
        }.padding(.bottom, 2)
    }
    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold)).foregroundStyle(StudioPalette.cyan)
            content().font(.caption).foregroundStyle(StudioPalette.ink)
        }.padding(13).frame(maxWidth: .infinity, alignment: .leading)
            .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(StudioPalette.panelLine.opacity(0.55), lineWidth: 1))
    }
    private func readinessCard(title: String, value: String, icon: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon).foregroundStyle(accent)
            Text(title).font(.caption).foregroundStyle(StudioPalette.muted)
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(StudioPalette.ink).lineLimit(2)
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(StudioPalette.panelRaised.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
    }
    private func settingField(_ title: String, value: Binding<String>, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(StudioPalette.cyan).frame(width: 18)
            Text(title).frame(maxWidth: .infinity, alignment: .leading)
            TextField(title, text: value).textFieldStyle(.roundedBorder).frame(width: 120)
        }
    }

    private func chooseModelDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if panel.runModal() == .OK, let url = panel.url {
            s.rememberFolderAccess(url)
            root = url.path
        }
    }

    private func saveSettings() {
        // Build the heterogeneous JSON dictionary outside the ViewBuilder.
        var values: JSON = [:]
        values["root"] = root
        values["endpoint"] = endpoint
        values["llama_bin"] = llama
        values["mlx_bin"] = mlx
        values["context"] = Int(context) ?? 8192
        values["gpu"] = Int(gpu) ?? 99
        values["max_tokens"] = Int(tokens) ?? 2048
        values["temperature"] = Double(temperature) ?? 0.35
        values["temperature_mode"] = temperatureMode
        values["idle_seconds"] = Int(idle) ?? 0
        values["startup_timeout"] = Int(startup) ?? 900
        let snapshot: JSON = values
        Task { await s.applySettings(snapshot) }
    }

    private func loadSettings() {
        let c = s.config
        root = s.root
        endpoint = c["endpoint"] as? String ?? "http://127.0.0.1:11434/v1"
        llama = c["llama_bin"] as? String ?? ""
        mlx = c["mlx_bin"] as? String ?? ""
        context = String(describing: c["context"] ?? 8192)
        gpu = String(describing: c["gpu"] ?? 99)
        tokens = String(describing: c["max_tokens"] ?? 2048)
        temperature = String(describing: c["temperature"] ?? 0.35)
        temperatureMode = String(describing: c["temperature_mode"] ?? "auto")
        idle = String(describing: c["idle_seconds"] ?? 0)
        startup = String(describing: c["startup_timeout"] ?? 900)
    }
}
@MainActor struct RuntimeFeedbackPane: View {
    @ObservedObject var s: Studio
    @State private var expanded = false
    var info: JSON { s.runtimeFeedback }
    var phase: String { info["phase"] as? String ?? "idle" }
    var loading: Bool { ["preparing", "probing", "loading"].contains(phase) }
    var blocked: Bool { ["blocked", "waiting", "permission_required"].contains(phase) }
    var failed: Bool { ["failed", "error"].contains(phase) }
    var finished: Bool { ["complete", "completed", "done", "ready", "loaded"].contains(phase) }
    var stopped: Bool { ["stopped", "cancelled", "canceled"].contains(phase) }
    var phaseTitle: String { loading ? "LOADING" : blocked ? "BLOCKED" : failed ? "ERROR" : finished ? "COMPLETE" : stopped ? "STOPPED" : "STATUS" }
    var phaseColor: Color { loading ? StudioPalette.cyan : blocked ? .orange : failed ? .red : finished ? StudioPalette.mint : stopped ? StudioPalette.muted : StudioPalette.cyan }
    var phaseIcon: String { loading ? "cpu" : blocked ? "hand.raised.fill" : failed ? "exclamationmark.triangle.fill" : finished ? "checkmark.circle.fill" : stopped ? "pause.circle.fill" : "waveform.path" }
    var detail: String { loading ? "Model setup is in progress. The current task remains open." : blocked ? "A permission or runtime dependency is preventing the next step." : failed ? "A runtime error was reported. Inspect the log for details." : finished ? "The reported runtime step has finished." : stopped ? "The run was stopped. Available output remains in the conversation." : "No model is currently active." }
    var logs: [String] { info["log"] as? [String] ?? [] }
    var seconds: String {
        if let n = info["load_elapsed"] as? NSNumber { return String(format: "%.0f s", n.doubleValue) }
        return "—"
    }
    var layers: String {
        let actual = info["offloaded_layers"] as? String ?? "not reported"
        let requested = (info["requested_layers"] as? NSNumber)?.stringValue ?? "—"
        return "GPU layers: \(actual) (requested \(requested))"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9).fill(phaseColor.opacity(0.15))
                    if loading { ProgressView().controlSize(.small).tint(phaseColor) }
                    else { Image(systemName: phaseIcon).foregroundStyle(phaseColor) }
                }.frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(phaseTitle).font(.system(size: 9, weight: .bold, design: .rounded)).tracking(0.8).foregroundStyle(phaseColor)
                        Spacer()
                        Text(seconds).monospacedDigit().font(.caption2).foregroundStyle(StudioPalette.muted)
                    }
                    Text(info["message"] as? String ?? (loading ? "Preparing the local model" : "Runtime status"))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(StudioPalette.ink).lineLimit(2)
                    Text(detail).font(.caption).foregroundStyle(StudioPalette.muted).fixedSize(horizontal: false, vertical: true)
                }
                if s.running { Button("Stop") { Task { await s.stop() } }.controlSize(.small).tint(.red) }
            }
            HStack(spacing: 12) {
                Label(info["model"] as? String ?? "No active model", systemImage: "cpu").lineLimit(1)
                Spacer(minLength: 4)
                Text(layers).lineLimit(2)
            }.font(.caption).foregroundStyle(StudioPalette.ink)
            Label(info["metal_status"] as? String ?? "Waiting for device evidence", systemImage: "gpucomputer")
                .font(.caption2).foregroundStyle(StudioPalette.muted).lineLimit(2)
            if let last = logs.last {
                Text(last).font(.caption2.monospaced()).foregroundStyle(StudioPalette.muted).lineLimit(2).textSelection(.enabled)
                    .padding(8).frame(maxWidth: .infinity, alignment: .leading).background(StudioPalette.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 7))
            }
            DisclosureGroup("Runtime log & device probe", isExpanded: $expanded) {
                ScrollView {
                    Text(logs.joined(separator: "\n") + "\n\nDevice probe:\n" + ((info["device_probe"] as? JSON)?["output"] as? String ?? "Not available"))
                        .font(.caption.monospaced()).foregroundStyle(StudioPalette.ink).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: 150)
            }.font(.caption).tint(StudioPalette.cyan)
        }.padding(12).background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(phaseColor.opacity(0.34), lineWidth: 1))
    }
}

@MainActor struct PerformancePane:View{
    @ObservedObject var s:Studio
    var hardware:JSON{s.dashboard["hardware"] as? JSON ?? [:]}
    func value(_ key:String)->String{guard let v=hardware[key],!(v is NSNull) else{return "Unavailable"};return String(describing:v)}
    func mem(_ key:String)->String{if let n=hardware[key] as? NSNumber{return byteLabel(n.int64Value)};return "Unavailable"}
    var body:some View{VStack(alignment:.leading,spacing:15){HStack{Text("Hardware & Model Performance").font(.title2.bold());Spacer();Button("Done"){s.showPerformance=false}};Text(s.appleStatus).font(.caption);Grid(alignment:.leading,horizontalSpacing:20,verticalSpacing:12){GridRow{metric("Chip",value("chip"));metric("CPU %",value("cpu_percent"));metric("System GPU % (if exposed)",value("gpu_percent"))};GridRow{metric("Unified memory",mem("total_bytes"));metric("Available estimate",mem("available_bytes"));metric("Runtime RSS",mem("runtime_rss_bytes"))};GridRow{metric("Engine",value("runtime"));metric("GPU layers offloaded",value("offloaded_layers"));metric("Metal evidence",value("metal_detected"))}};Text("Active model: \(value("active"))").font(.caption);HStack{Button("Benchmark all local models"){Task{await s.benchmark()}}.disabled(s.locked || s.models.isEmpty);Button("Stop"){Task{await s.stop()}};Button("Unload model"){Task{await s.unload()}}.disabled(s.locked);Button("Open benchmarks.html"){if let path=s.dashboard["benchmark_report_path"] as? String{NSWorkspace.shared.open(URL(fileURLWithPath:path))}};Spacer();Button("Refresh"){Task{await s.refreshPerformance()}}};ScrollView{VStack(alignment:.leading,spacing:10){RuntimeFeedbackPane(s:s);Text("Benchmark progress").font(.headline);Text(pretty(s.dashboard["progress"] ?? [:])).font(.caption.monospaced());Text("Last generation").font(.headline);Text(pretty(s.dashboard["last_generation"] ?? [:])).font(.caption.monospaced());Text("Recorded benchmark results").font(.headline);Text(pretty(s.dashboard["benchmarks"] ?? [:])).font(.caption.monospaced())}.textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)}}.padding(22).frame(width:760,height:580).task{await s.refreshPerformance()}}
    func metric(_ title:String,_ value:String)->some View{VStack(alignment:.leading){Text(title).font(.caption).foregroundStyle(.secondary);Text(value).font(.headline).lineLimit(2)}.frame(maxWidth:.infinity,alignment:.leading).padding(10).background(Color.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:8))}
}

@MainActor final class AppDelegate:NSObject,NSApplicationDelegate{
    var studio:Studio?
    func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply{if let s=studio,!s.canDiscard(){return .terminateCancel};return .terminateNow}
    func applicationWillTerminate(_ notification:Notification){studio?.shutdown()}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
}
@MainActor final class StudioInfo: ObservableObject {
    @Published private(set) var checking = false
    private let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "Unknown"
    private let build = Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? "Unknown"

    func about() {
        NSApp.activate(ignoringOtherApps:true)
        NSApp.orderFrontStandardAboutPanel(options:[
            .applicationName: "LLM Studio", .applicationVersion: version, .version: build,
            .applicationIcon: NSApp.applicationIconImage as Any,
            .credits: NSAttributedString(string:"Chat, code and run agents on your Mac.\n\nView LLM Studio on GitHub",
                attributes:[.link:StudioRelease.page.deletingLastPathComponent()])
        ])
    }

    func check() {
        guard !checking else { return }
        checking = true
        Task {
            defer { checking = false }
            let panel = NSAlert()
            var destination = StudioRelease.page
            do {
                guard let current = StudioVersion(version) else { throw URLError(.cannotParseResponse) }
                let release = try await StudioRelease.fetch(for:current)
                let channel = current.suffix.isEmpty ? "stable releases" : "stable releases and previews"
                if let release, let next = StudioVersion(release.tag_name), current < next {
                    panel.messageText = "LLM Studio \(release.tag_name) is available"
                    panel.informativeText = "You have \(version) (\(build)). Review the release notes and installer on GitHub."
                    destination = release.url
                } else if release != nil {
                    panel.messageText = "LLM Studio is up to date"
                    panel.informativeText = "You have \(version) (\(build)). Checked \(channel) on GitHub."
                } else {
                    panel.messageText = "No matching releases yet"
                    panel.informativeText = "You have \(version) (\(build)). GitHub has no published \(channel) matching this channel."
                }
            } catch {
                panel.messageText = "Couldn’t check for updates"
                panel.informativeText = error.localizedDescription
                panel.alertStyle = .warning
            }
            panel.addButton(withTitle:destination == StudioRelease.page ? "OK" : "View Release")
            panel.addButton(withTitle:destination == StudioRelease.page ? "Open GitHub Releases" : "Later")
            NSApp.activate(ignoringOtherApps:true)
            let result = panel.runModal()
            if result == (destination == StudioRelease.page ? .alertSecondButtonReturn : .alertFirstButtonReturn) {
                NSWorkspace.shared.open(destination)
            }
        }
    }
}

@main @MainActor struct StudioApplication:App{
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var studio=Studio()
    @StateObject private var info = StudioInfo()
    @ViewBuilder private var informationItems: some View {
        Button("About LLM Studio") { info.about() }
        Button(info.checking ? "Checking for Updates…" : "Check for Updates…") { info.check() }
            .disabled(info.checking)
    }
    private func reveal(_ mode: StudioMode? = nil) {
        if let mode, !studio.locked { studio.mode = mode.rawValue }
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first(where: { $0.canBecomeMain && !($0 is NSPanel) }) {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
        }
    }

    private var menuIcon: NSImage {
        guard let icon = Bundle.main.image(forResource:"StudioTemplate") else {
            return NSImage(systemSymbolName:"chevron.left.forwardslash.chevron.right",accessibilityDescription:"LLM Studio")!
        }
        icon.isTemplate = true
        icon.size = NSSize(width:18,height:18)
        return icon
    }

    var body:some Scene{
        MenuBarExtra {
            Button("Show LLM Studio") { reveal() }
            Divider()
            ForEach(StudioMode.allCases) { mode in
                Button { reveal(mode) } label: {
                    Label(mode == .coding ? "Code" : mode.title, systemImage:mode.symbolName)
                }.disabled(studio.locked)
            }
            Divider()
            informationItems
            Divider()
            Button("Settings…") { reveal(); studio.showSettings = true }
            Button("Quit LLM Studio") { NSApp.terminate(nil) }
        } label: {
            Image(nsImage:menuIcon).accessibilityLabel("LLM Studio")
        }
        WindowGroup("LLM Coding Studio"){StudioView(s:studio).onAppear{delegate.studio=studio}
            .onOpenURL { url in
                guard url.scheme == Bundle.main.bundleIdentifier, url.host == "mode",
                      let mode = StudioMode(rawValue:url.lastPathComponent) else { return }
                reveal(mode)
            }
        }.defaultSize(width:1250,height:800).commands{
        CommandGroup(replacing:.appInfo) { informationItems }
        CommandGroup(replacing:.newItem){Button("Open Project…"){Task{await studio.chooseWorkspace()}}.keyboardShortcut("o",modifiers:.command).disabled(!studio.ready || studio.locked)};CommandGroup(after:.appSettings){if FileManager.default.fileExists(atPath: "/Applications/LLM Studio Setup.app") {
            Button("Model Setup…") {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/LLM Studio Setup.app"))
            }
        }
        Button("Studio Settings…"){studio.showSettings=true}.keyboardShortcut(",",modifiers:.command)}}}
}
