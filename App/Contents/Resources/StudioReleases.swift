import Foundation

struct StudioVersion: Comparable {
    let numbers: [Int]
    let suffix: [String]

    init?(_ raw: String) {
        let tag = raw.hasPrefix("v") ? String(raw.dropFirst()) : raw
        let pattern = #"^[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*)?(\+[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*)?\z"#
        guard tag.range(of: pattern, options: .regularExpression) != nil else { return nil }
        let parts = tag.prefix { $0 != "+" }.split(separator: "-", maxSplits: 1)
        let core = parts[0].split(separator: ".")
        numbers = core.compactMap { Int($0) }
        suffix = parts.count == 1 ? [] : parts[1].split(separator: ".").map(String.init)
        guard numbers.count == 3, zip(core,numbers).allSatisfy({ String($0.1) == $0.0 }),
              !suffix.contains(where: { $0.count > 1 && $0.first == "0" && $0.allSatisfy(\.isNumber) })
        else { return nil }
    }

    static func < (a: Self, b: Self) -> Bool {
        if a.numbers != b.numbers { return a.numbers.lexicographicallyPrecedes(b.numbers) }
        if a.suffix.isEmpty != b.suffix.isEmpty { return !a.suffix.isEmpty }
        for (x,y) in zip(a.suffix,b.suffix) where x != y {
            let xn = x.allSatisfy(\.isNumber), yn = y.allSatisfy(\.isNumber)
            if xn != yn { return xn }
            if xn && x.count != y.count { return x.count < y.count }
            return x < y
        }
        return a.suffix.count < b.suffix.count
    }
}

struct StudioRelease: Decodable {
    let tag_name: String
    let draft, prerelease: Bool
    static let page = URL(string:"https://github.com/allengeer/llmstudio/releases")!
    var url: URL { Self.page.appendingPathComponent("tag").appendingPathComponent(tag_name) }

    static func latest(_ releases: [Self], for installed: StudioVersion) -> Self? {
        var best: (StudioVersion, Self)?
        for release in releases where !release.draft {
            guard let version = StudioVersion(release.tag_name) else { continue }
            if installed.suffix.isEmpty && (release.prerelease || !version.suffix.isEmpty) { continue }
            if let best, best.0 >= version { continue }
            best = (version, release)
        }
        return best?.1
    }

    static func fetch(for installed: StudioVersion) async throws -> Self? {
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        var releases = [Self]()
        for page in 1...10 {
            let url = URL(string:"https://api.github.com/repos/allengeer/llmstudio/releases?per_page=100&page=\(page)")!
            var request = URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:15)
            request.setValue("LLM-Studio",forHTTPHeaderField:"User-Agent")
            request.setValue("application/vnd.github+json",forHTTPHeaderField:"Accept")
            let (data,response) = try await session.data(for:request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let message = [403,429].contains(status) ? "GitHub limited this request. Try again later." : "GitHub returned HTTP \(status). Try again later."
                throw NSError(domain:"StudioReleases",code:status,userInfo:[NSLocalizedDescriptionKey:message])
            }
            releases += try JSONDecoder().decode([Self].self,from:data)
            if http.value(forHTTPHeaderField:"Link")?.contains("rel=\"next\"") != true {
                return latest(releases,for:installed)
            }
        }
        throw URLError(.dataLengthExceedsMaximum)
    }
}
