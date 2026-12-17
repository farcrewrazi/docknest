import SwiftUI

enum LaunchMotion: String, Codable, CaseIterable {
    case spring = "Spring", ripple = "Ripple", rise = "Rise", fade = "Fade"
}

struct LaunchItem: Decodable, Identifiable {
    let id, name, path: String
}

struct LauncherGrid: View {
    let name: String
    let items: [LaunchItem]
    let motion: LaunchMotion
    let preview: Bool
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var shown = false
    @State private var hovered: String?
    @State private var missing: String?

    static func columnCount(_ count: Int) -> Int { min(5, max(3, Int(ceil(sqrt(Double(count)))))) }
    var columns: Int { Self.columnCount(items.count) }
    var rows: Int { min(4, max(1, (items.count + columns - 1) / columns)) }
    var size: CGSize { CGSize(width: columns * 92 + 40, height: rows * 98 + 80) }
    var effect: LaunchMotion { reduce ? .fade : motion }

    func launch(_ item: LaunchItem) {
        guard !preview else { return }
        let url = URL(fileURLWithPath:item.path)
        guard url.pathExtension.lowercased() == "app", Bundle(url:url)?.bundleIdentifier == item.id,
              NSWorkspace.shared.open(url) else {
            missing = item.name
            return
        }
        close()
    }

    func tile(_ item: LaunchItem, _ index: Int) -> some View {
        let active = hovered == item.id
        return Button { launch(item) } label: {
            VStack(spacing:4) {
                Image(nsImage:NSWorkspace.shared.icon(forFile:item.path))
                    .resizable().scaledToFit().frame(width:58,height:58)
                Text(item.name).font(.system(size:12,weight:.medium)).lineLimit(1).truncationMode(.middle)
            }
            .frame(width:88,height:94)
            .background(.primary.opacity(active ? 0.09 : 0),in:RoundedRectangle(cornerRadius:16))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(item.name)
        .onHover { inside in hovered = inside ? item.id : nil }
        .opacity(shown ? 1 : 0)
        .scaleEffect(shown || effect != .ripple ? 1 : 0.35)
        .offset(y:shown || effect != .rise ? 0 : 28)
        .animation(effect == .ripple ? .spring(response:0.36,dampingFraction:0.7).delay(Double(min(index,12))*0.025)
            : .easeOut(duration:0.22), value:shown)
    }

    var body: some View {
        VStack(spacing:8) {
            HStack {
                Text(name).font(.title3.bold()).lineLimit(1)
                Text("\(items.count)").foregroundStyle(.secondary)
                Spacer()
                Button(action:close) { Image(systemName:"xmark.circle.fill").font(.title3) }
                    .buttonStyle(.plain).foregroundStyle(.secondary).keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Close")
            }.frame(height:28)
            if items.isEmpty {
                Text("Add apps in DockNest").foregroundStyle(.secondary).frame(maxWidth:.infinity,maxHeight:.infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns:Array(repeating:GridItem(.fixed(92),spacing:0),count:columns),spacing:4) {
                        ForEach(Array(items.enumerated()),id:\.element.id) { index, item in tile(item,index) }
                    }
                }
            }
        }
        .padding(20).frame(width:size.width,height:size.height)
        .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:28,style:.continuous))
        .overlay(RoundedRectangle(cornerRadius:28,style:.continuous).strokeBorder(.white.opacity(0.25)))
        .scaleEffect(shown || effect != .spring ? 1 : 0.55,anchor:.bottom)
        .opacity(shown ? 1 : 0)
        .animation(effect == .spring ? .spring(response:0.38,dampingFraction:0.76) : .easeOut(duration:0.16),value:shown)
        .onAppear { DispatchQueue.main.async { shown = true } }
        .alert("App unavailable",isPresented:Binding(get:{missing != nil},set:{if !$0 { missing=nil }})) {
            Button("OK"){ missing=nil }
        } message: { Text("Reconnect the drive for \(missing ?? "this app") or repair aliases in DockNest.") }
    }
}
