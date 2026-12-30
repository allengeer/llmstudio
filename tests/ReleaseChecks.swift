import Foundation

@main struct ReleaseChecks {
    static func main() async throws {
        let stable = StudioVersion("0.5.1")!
        let preview = StudioVersion("0.5.1-dev")!
        precondition(preview < stable)
        precondition(StudioVersion("v0.5.1+build.50") == stable)
        precondition(StudioVersion("0.5.10")! > StudioVersion("0.5.9")!)
        precondition(StudioVersion("1.0.0-rc.9")! < StudioVersion("1.0.0-rc.12")!)
        for tag in ["", "v", "0.3", "v0.1.1/a", "1.0.0-02", "01.2.3"] {
            precondition(StudioVersion(tag) == nil)
        }
        let sample = """
        [
          {"tag_name":"v2.0.0","draft":true,"prerelease":false},
          {"tag_name":"v0.7.0","draft":false,"prerelease":true},
          {"tag_name":"v0.6.0","draft":false,"prerelease":false},
          {"tag_name":"v0.5.1","draft":false,"prerelease":false},
          {"tag_name":"v1.0.0-beta","draft":false,"prerelease":false},
          {"tag_name":"nightly","draft":false,"prerelease":false}
        ]
        """
        let releases = try JSONDecoder().decode([StudioRelease].self,from:Data(sample.utf8))
        precondition(StudioRelease.latest([],for:preview) == nil)
        precondition(StudioRelease.latest(releases,for:stable)?.tag_name == "v0.6.0")
        precondition(StudioRelease.latest(releases,for:preview)?.tag_name == "v1.0.0-beta")
        precondition(StudioRelease.latest([releases[1]],for:stable) == nil)
        precondition(StudioRelease.latest([releases[1]],for:preview)?.url.absoluteString ==
            "https://github.com/allengeer/llmstudio/releases/tag/v0.7.0")
        print("Release checks passed.")
        if CommandLine.arguments.contains("--live") {
            let latest = try await StudioRelease.fetch(for:preview)
            print("Live release check:",latest?.tag_name ?? "no matching releases")
        }
    }
}
