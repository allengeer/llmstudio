import SwiftUI
import Metal
import UniformTypeIdentifiers

struct Weight: Decodable, Identifiable {
    let name, file, repo: String
    let size: Int64
    let coding: Bool
    var id: String { name }
    var gb: String { String(format: "%.2f GB", Double(size)/1e9) }
}

struct Request: Encodable {
    let action, root, name: String
    let pipeline: Bool
    let roles: [String:String]
    let speed: Double
}

struct Reply: Decodable {
    var error, path: String?
    var speed: Double?
    var free: Int64?
}

let resources = Bundle.main.resourceURL!
let studioPath = "/Applications/LLM Coding Studio.app"
let privatePython = studioPath + "/Contents/Resources/python/bin/python3"
let support = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
let pipelineRoot = support.appendingPathComponent("GPU Pipeline")
let defaultFolder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Models")
let steps = ["Welcome", "Your Mac", "Models", "Storage", "Services", "Review", "Finish"]
let modes = ["agent","coding","chat"]
let titles = ["Agent", "Code", "Q&A"]
let icons = ["point.3.connected.trianglepath.dotted", "chevron.left.forwardslash.chevron.right", "bubble.left.and.bubble.right"]
let uses = ["Plan multi-step tasks, inspect a project and review proposed commands before allowing changes.",
            "Ask for a patch or explanation with the current file or selection as context.",
            "Chat about a document, summarize an attachment or ask a general question."]

func readJSON(_ url: URL) -> [String:Any] {
    guard let data = try? Data(contentsOf: url) else { return [:] }
    return (try? JSONSerialization.jsonObject(with: data)) as? [String:Any] ?? [:]
}

func runHelper(_ request: Request) async throws -> Reply {
    try await Task.detached {
        let task = Process(), output = Pipe(), input = Pipe()
        task.executableURL = URL(fileURLWithPath: privatePython)
        task.arguments = ["-IB", resources.appendingPathComponent("model_setup.py").path]
        task.standardInput = input
        task.standardOutput = output
        task.environment = ["HOME":NSHomeDirectory(), "PATH":"/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin",
                            "LANG":"en_US.UTF-8","TMPDIR":NSTemporaryDirectory(),"HOMEBREW_NO_AUTO_UPDATE":"1"]
        let payload = try JSONEncoder().encode(request)
        try task.run()
        input.fileHandleForWriting.write(payload)
        input.fileHandleForWriting.closeFile()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        let reply = try JSONDecoder().decode(Reply.self, from:data)
        if let error = reply.error { throw NSError(domain:"Setup",code:1,userInfo:[NSLocalizedDescriptionKey:error]) }
        guard task.terminationStatus == 0 else { throw CocoaError(.executableLoad) }
        return reply
    }.value
}

@MainActor final class Setup: ObservableObject {
    let gpu = MTLCreateSystemDefaultDevice()
    let ram = ProcessInfo.processInfo.physicalMemory
    let catalog: [Weight]
    @Published var step = 0
    @Published var roles: [String:String] = [:]
    @Published var folder = defaultFolder
    @Published var speed = 0.0
    @Published var free: Int64 = 0
    @Published var pipeline = false
    @Published var hot = false
    @Published var brew = false
    @Published var busy = ""
    @Published var warning = ""
    @Published var report: [String] = []
    @Published var pipelineCount: Int?
    @Published var ready = false
    @Published var acknowledged = false
    @Published var hasRuntime = false
    @Published var hotPackage = resources.appendingPathComponent("HotModel.pkg")
    let hotApp = URL(fileURLWithPath:"/Applications/HotModel.app")
    var canUseHot: Bool { [hotApp,hotPackage].contains { FileManager.default.fileExists(atPath:$0.path) } }
    var budget: Int64 {
        guard let gpu else { return 0 }
        return max(0,min(Int64(ram) - 4 * 1024*1024*1024, Int64(gpu.recommendedMaxWorkingSetSize)) - 1536*1024*1024)
    }
    var selected: [Weight] { catalog.filter { roles.values.contains($0.name) } }
    var needed: Int64 { selected.filter { !FileManager.default.fileExists(atPath:folder.appendingPathComponent($0.file).path) }.reduce(0){$0+$1.size} }
    var seconds: Double { Double(selected.map(\.size).max() ?? 0)/1e6/max(1,speed) }
    var slow: Bool { speed < 300 || seconds > 15 }
    var running: Bool {
        let identifier = Bundle(url: URL(fileURLWithPath:studioPath))?.bundleIdentifier
        return NSWorkspace.shared.runningApplications.contains {
            $0.bundleURL?.path == studioPath || (identifier != nil && $0.bundleIdentifier == identifier)
        }
    }
    var available: [Weight] { catalog.filter { $0.size <= budget } }
    init() {
        catalog = (try? JSONDecoder().decode([Weight].self,from:Data(contentsOf:resources.appendingPathComponent("models.json")))) ?? []
        let saved = readJSON(support.appendingPathComponent("LLM Coding Studio/settings.json"))
        if let path = saved["root"] as? String { folder = URL(fileURLWithPath:path) }
        refresh()
        if (pipelineCount ?? 0) == 0 { recommend() }
        if let savedRoles = saved["mode_models"] as? [String:String] {
            roles = savedRoles.compactMapValues { path in
                available.first { $0.file == URL(fileURLWithPath:path).lastPathComponent }?.name
            }
        }
    }
    func refresh() {
        pipelineCount = (readJSON(pipelineRoot.appendingPathComponent("config.json"))["models"] as? [Any])?.count
        ready = FileManager.default.fileExists(atPath:pipelineRoot.appendingPathComponent("pipeline.sock").path)
        hasRuntime = ["/opt/homebrew/bin/llama-server","/usr/local/bin/llama-server"].contains { FileManager.default.isExecutableFile(atPath:$0) }
    }
    func recommend() {
        let general = available.filter { !$0.coding }.max { $0.size < $1.size }
        let code = available.filter(\.coding).max { $0.size < $1.size }
        roles = ["chat":general?.name ?? "", "agent":available.first { $0.name.contains("30B-A3B") }?.name ?? general?.name ?? "", "coding":code?.name ?? ""]
    }
    func chooseHotModel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension:"pkg")!]
        panel.prompt = "Use trusted HotModel installer"
        if panel.runModal() == .OK, let url = panel.url {
            hotPackage = url
            hot = true
        }
    }
    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Use this folder"
        if panel.runModal() == .OK, let url = panel.url {
            folder = url
            speed = 0
            warning = ""
            acknowledged = false
        }
    }
    func request(_ action:String, _ name:String = "") async throws -> Reply {
        try await runHelper(Request(action:action,root:folder.path,name:name,pipeline:pipeline,roles:roles,speed:speed))
    }
    func probe() async {
        busy = "Writing and reading a temporary 128 MiB file…"
        defer { busy = "" }
        speed = 0
        warning = ""
        acknowledged = false
        do {
            if folder == defaultFolder { try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true) }
            let result = try await request("probe")
            speed = result.speed ?? 0
            free = result.free ?? 0
        } catch { warning = error.localizedDescription }
    }
    func apply() async {
        refresh()
        guard FileManager.default.isExecutableFile(atPath:privatePython) else {
            warning = "Reinstall Studio to restore the bundled Python runtime."
            return
        }
        guard !running else { warning = "Quit LLM Coding Studio before saving so it can reload your settings."; return }
        guard !pipeline || ready else { warning = "Finish the GPU Pipeline installation or turn it off under Services."; return }
        warning = ""
        report = []
        busy = "Saving model location and choices…"
        defer { busy = "" }
        do {
            _ = try await request("save")
            report.append("Saved " + folder.path)
            if hot && !selected.isEmpty {
                let result = try await request("handoff")
                report.append("Queued for HotModel at " + (result.path ?? ""))
                let installed = FileManager.default.fileExists(atPath:hotApp.path)
                let opened = NSWorkspace.shared.open(installed ? hotApp : hotPackage)
                report.append(opened ? "Check HotModel for import confirmation. Studio has not downloaded these files." : "Could not open HotModel. Retry using direct downloads.")
            } else if !selected.isEmpty {
                if !hasRuntime && brew {
                    busy = "Installing llama.cpp with Homebrew…"
                    do { _ = try await request("runtime") } catch { report.append("Runtime installation failed. " + error.localizedDescription) }
                    refresh()
                }
                if !hasRuntime { report.append("Install llama.cpp before running GGUF models.") }
                var registered = false
                for (index, row) in selected.enumerated() {
                    busy = "\(index+1) of \(selected.count)  •  Downloading and verifying \(row.name)  •  \(row.gb)"
                    do {
                        _ = try await request("download",row.name)
                        report.append("Verified " + row.name)
                        registered = pipeline
                    } catch { report.append(row.name + " — " + error.localizedDescription) }
                }
                if registered {
                    do { _ = try await request("restart"); report.append("Requested GPU Pipeline restart.") }
                    catch { report.append("Restart GPU Pipeline manually. " + error.localizedDescription) }
                }
            }
            step = 6
        } catch { warning = error.localizedDescription }
    }
}

struct Wizard: View {
    @StateObject var s = Setup()
    @Environment(\.dismiss) var dismiss
    var body: some View {
        HStack(spacing:0) {
            VStack(alignment:.leading,spacing:23) {
                Image(nsImage:NSApplication.shared.applicationIconImage).resizable().frame(width:64,height:64)
                Text("LLM Studio").font(.title2.bold()).padding(.bottom,16)
                ForEach(steps.indices,id:\.self) { i in
                    Label(steps[i],systemImage: i < s.step ? "checkmark.circle.fill" : "\(i+1).circle")
                        .font(.headline).foregroundStyle(i == s.step ? Color.white : Color.white.opacity(0.62))
                }
                Spacer()
                Text("SETUP  /  MAC").font(.caption.bold()).tracking(2).foregroundStyle(.mint)
            }.padding(28).frame(width:190,alignment:.leading).background(Color(red:0.05,green:0.18,blue:0.19))
            VStack(alignment:.leading,spacing:16) {
                Text(["Meet your local workspace","Check your Mac","Choose models by task","Store your models","Choose optional services","Review setup","Setup summary"][s.step]).font(.largeTitle.bold())
                ScrollView {
                    VStack(alignment:.leading,spacing:16) { page }.frame(maxWidth:.infinity,alignment:.leading).padding(3)
                }
                if !s.warning.isEmpty { Text(s.warning).foregroundStyle(.red).textSelection(.enabled) }
                if !s.busy.isEmpty { HStack { ProgressView().controlSize(.small); Text(s.busy) } }
                Divider()
                HStack {
                    if s.step > 0 {
                        Button(s.step == 6 ? "Review choices" : "Back") {
                            s.step = s.step == 6 ? 2 : s.step - 1
                            s.warning = ""
                            s.acknowledged = false
                        }
                    }
                    Spacer()
                    Button(s.step == 6 ? "Open Studio" : s.step == 5 ? "Apply setup" : "Continue") {
                        s.warning = ""
                        if s.step == 6 {
                            if NSWorkspace.shared.open(URL(fileURLWithPath:studioPath)) { dismiss() }
                            else { s.warning = "Open LLM Coding Studio from Applications." }
                        } else if s.step == 5 { Task { await s.apply() } }
                        else {
                            if s.step == 2 { s.speed = 0; s.acknowledged = false }
                            if s.selected.isEmpty { s.hot = false }
                            s.step += 1
                            s.refresh()
                        }
                    }.keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent).disabled(blocked)
                }
            }.padding(32).disabled(!s.busy.isEmpty)
        }.frame(width:825,height:575).interactiveDismissDisabled(!s.busy.isEmpty)
    }
    var blocked: Bool {
        if s.step == 3 { return s.speed <= 0 || s.needed + 512000000 > s.free || (s.slow && !s.acknowledged) }
        if s.step == 4 { return s.pipeline && !s.ready }
        return false
    }
    @ViewBuilder var page: some View {
        switch s.step {
        case 0:
            Text("Studio runs language models on your Mac. Start with one model or choose a specialist for each task.")
            ForEach(0..<3,id:\.self) { index in
                GroupBox {
                    Text(uses[index]).frame(maxWidth:.infinity,alignment:.leading).padding(6)
                } label: { Label(titles[index],systemImage:icons[index]).font(.headline) }
            }
            Text("This guide uses compressed GGUF weights with llama.cpp. Compatible MLX models and local servers can also be configured later in Studio.").foregroundStyle(.secondary)
        case 1:
            Label(s.gpu?.name ?? "Metal GPU unavailable",systemImage:"cpu").font(.title2)
            LabeledContent("Physical memory",value:"\(s.ram >> 30) GiB")
            LabeledContent("Metal recommended working set",value:"\((s.gpu?.recommendedMaxWorkingSetSize ?? 0) >> 20) MiB")
            LabeledContent("Estimated room for one model",value:"\(s.budget >> 20) MiB")
            Divider()
            Text("We reserve 4 GiB for macOS and 1.5 GiB for context and runtime overhead. Metal shares system memory. Larger prompts and other apps may require smaller models.")
            Text(s.available.isEmpty ? "No catalog model fits this estimate. Use existing models or configure a local server." : "Recommendations assume one model loaded at a time.").foregroundStyle(.secondary)
            if let n = s.pipelineCount { Label("\(n) registered GPU Pipeline models found",systemImage:"tray.full") }
        case 2:
            Text("Agent needs instruction following and tool use. Code benefits from a code specialist. Q&A uses a general chat model. Shared selections download once.")
            HStack {
                Button("Recommend for this Mac") { s.recommend() }
                Button("Use existing / skip downloads") { s.roles = [:] }
            }
            ForEach(modes.indices,id:\.self) { i in
                Picker(titles[i],selection: Binding(get:{s.roles[modes[i]] ?? ""},set:{s.roles[modes[i]] = $0})) {
                    Text("Use existing / choose later").tag("")
                    ForEach(s.available) { row in Text(row.name + "   ·   " + row.gb).tag(row.name) }
                }
            }
            if let count = s.pipelineCount, count > 0 {
                Text("You have \(count) registered models. Choose Recommend for this Mac for additional downloads.")
            }
            Text("Recommendations favor the largest fitting Qwen3 general model, Qwen Coder for code and Qwen3 Coder for agent tasks when it fits. These are estimates, not measured quality rankings.").foregroundStyle(.secondary)
            Text("\(s.selected.count) unique models  •  Up to " + String(format:"%.2f GB",Double(s.needed)/1e9)).bold()
        case 3:
            Text("Studio lives in Applications. Choose where to keep the model weights. You can use a fast external drive.")
            Text(s.folder.path).font(.body.monospaced()).textSelection(.enabled)
            HStack {
                Button("Choose folder…") { s.choose() }
                Button("Test read speed") { Task { await s.probe() } }
            }
            Text("The test writes a temporary 128 MiB file, reads it without caching and removes it.").foregroundStyle(.secondary)
            if s.speed > 0 {
                Text(String(format:"%.0f MB/s   •   %.1f GB free",s.speed,Double(s.free)/1e9)).font(.title2.bold())
                Text(String(format:"%.1f seconds to read the largest selection. Actual startup also includes model initialization.",s.seconds))
                if s.needed + 512000000 > s.free { Text("Insufficient storage. Choose another folder or fewer models.").foregroundStyle(.red) }
                if s.slow {
                    Text("Below 300 MB/s or above 15 seconds for a single read. A faster SSD may improve switching.").foregroundStyle(.orange)
                    Toggle("Use this folder anyway",isOn:$s.acknowledged)
                } else { Label("Read speed meets the target",systemImage:"checkmark.circle") }
            }
        case 4:
            Toggle(s.ready ? "Register new models with GPU Pipeline" : "Install GPU Pipeline",isOn:$s.pipeline)
            Text("Shares the GPU between clients and starts at login. Registering local downloads restarts the service. Finish active jobs first.").foregroundStyle(.secondary)
            if s.pipeline && !s.ready {
                HStack {
                    Button("Open GPU Pipeline installer…") { NSWorkspace.shared.open(resources.appendingPathComponent("GPU Pipeline.pkg")) }
                    Button("Check again") { s.refresh() }
                }
                Text("Finish the separate installer, then check again. Existing service software may be replaced.")
            }
            Divider()
            Toggle(FileManager.default.fileExists(atPath:s.hotApp.path) ? "Send selections to HotModel" : "Install HotModel and send selections",isOn:$s.hot)
                .disabled(!s.canUseHot || s.selected.isEmpty)
            Text(s.canUseHot ? "HotModel receives a local import file with your folder, roles and selected weights. Confirm import in HotModel." : "No HotModel app or installer is available in this build. Studio will download your selections directly.").foregroundStyle(.secondary)
            if !s.canUseHot && !s.selected.isEmpty {
                Button("Choose a HotModel installer…") { s.chooseHotModel() }
            }
            if s.hot && !FileManager.default.fileExists(atPath:s.hotApp.path) {
                Text(s.hotPackage.path).font(.caption).textSelection(.enabled)
            }
            if !s.hot && !s.hasRuntime && !s.selected.isEmpty {
                if FileManager.default.isExecutableFile(atPath:"/opt/homebrew/bin/brew") {
                    Toggle("Install llama.cpp using Homebrew",isOn:$s.brew)
                } else {
                    Link("Homebrew is needed for automatic llama.cpp setup",destination:URL(string:"https://brew.sh")!)
                }
                Text("Downloaded GGUF files need llama-server to run.").foregroundStyle(.orange)
            }
        case 5:
            Text(s.folder.path).textSelection(.enabled)
            Text(s.pipeline ? "Register with GPU Pipeline" : "Leave GPU Pipeline unchanged")
            if s.selected.isEmpty { Text("Skip downloads. Existing models stay in place.") }
            else {
                Text(s.hot ? "Queue for HotModel" : "Download from Hugging Face and verify SHA-256").bold()
                ForEach(s.selected) { row in
                    Link(row.name + "  •  " + row.gb + "  ↗",destination:URL(string:"https://huggingface.co/"+row.repo)!)
                }
                Text("Open each model card to review license terms. Existing matching files are verified and reused. Keep setup open until it finishes.")
            }
            if s.running { Text("Quit Studio before applying changes.").foregroundStyle(.orange) }
        default:
            ForEach(s.report.indices,id:\.self) { i in Text(s.report[i]).textSelection(.enabled) }
            Text("In Studio, switch between Agent, Code and Chat. Check the toolbar model and try a short prompt. Reopen LLM Studio Setup from Applications to retry or change models.").foregroundStyle(.secondary)
        }
    }
}

@main struct StudioSetup: App {
    var body: some Scene {
        Window("LLM Studio Setup",id:"setup") { Wizard() }.windowResizability(.contentSize)
    }
}
