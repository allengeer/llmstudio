import WidgetKit
import SwiftUI
import AppKit

struct Entry: TimelineEntry { let date = Date() }
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry() }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry()], policy: .never))
    }
}

struct Shortcuts: View {
    @Environment(\.widgetFamily) private var family
    let scheme = Bundle.main.object(forInfoDictionaryKey: "StudioScheme") as! String
    let actions = [("chat","Chat","bubble.left"),("coding","Code","chevron.left.forwardslash.chevron.right"),("agent","Agent","sparkles")]
    var body: some View {
        let wide = family == .systemMedium
        VStack(alignment:.leading, spacing:wide ? 15 : 6) {
            HStack(spacing:7) {
                if let file = Bundle.main.url(forResource:"StudioMark",withExtension:"png"), let logo = NSImage(contentsOf:file) {
                    Image(nsImage:logo).resizable().scaledToFit().frame(width:wide ? 42 : 29)
                }
                Text("LLM Studio").font(.system(size:wide ? 21 : 14,weight:.bold)).lineLimit(1).minimumScaleFactor(0.75)
            }
            let layout = wide ? AnyLayout(HStackLayout(spacing:7)) : AnyLayout(VStackLayout(spacing:4))
            layout {
                ForEach(actions, id: \.0) { action in
                    Link(destination:URL(string:"\(scheme)://mode/\(action.0)")!) {
                        HStack(spacing:6) {
                            Image(systemName:action.2).frame(width:18).foregroundStyle(Color(red:0.95,green:0.73,blue:0.41))
                            Text(action.1).lineLimit(1)
                        }.font(.system(size:wide ? 13 : 12,weight:.medium))
                        .padding(.horizontal,wide ? 3 : 8)
                        .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:wide ? .center : .leading)
                        .background(.white.opacity(0.12),in:RoundedRectangle(cornerRadius:8))
                    }
                }
            }
        }
        .foregroundStyle(Color(red:0.95,green:0.93,blue:0.89))
        .containerBackground(for:.widget) {
            LinearGradient(colors:[Color(red:0.21,green:0.35,blue:0.28),Color(red:0.06,green:0.17,blue:0.15)],startPoint:.topLeading,endPoint:.bottomTrailing)
        }
    }
}

@main struct StudioWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:"StudioShortcuts",provider:Provider()) { _ in Shortcuts() }
            .configurationDisplayName("LLM Studio")
            .description("Open Chat, Code or Agent on your Mac.")
            .supportedFamilies([.systemSmall,.systemMedium])
    }
}
