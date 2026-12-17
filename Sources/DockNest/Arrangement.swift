import SwiftUI

struct CategoryGrid: View {
    let group: Group
    let items: [Item]
    let searching: Bool
    @ObservedObject var library: Library
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag: Drag?
    @GestureState private var tracking = false

    private var settle: Animation? { reduceMotion ? nil : .easeOut(duration: 0.14) }

    private struct Drag {
        let id: String
        let point: CGPoint
        let translation: CGSize
    }

    private var manual: Bool { (group.order ?? .manual) == .manual && !searching }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if (group.order ?? .manual) == .manual && group.apps.count > 1 {
                Text(searching ? "Clear search to reorder apps." : "Drag an app to move it. Changes save automatically.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            GeometryReader { viewport in
                let layout = AppGridLayout(width: viewport.size.width, count: items.count)
                let source = drag.flatMap { current in items.firstIndex { $0.id == current.id } }
                let target = drag.flatMap { layout.destination($0.point) }
                ScrollView {
                    ZStack(alignment: .topLeading) {
                        if let target {
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                                .frame(width: layout.step - 10, height: 124)
                                .position(layout.center(target))
                                .allowsHitTesting(false)
                        }
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, app in
                            let lifted = drag?.id == app.id
                            let slot = layout.slot(index, from: source, to: target)
                            tile(app, layout: layout)
                                .frame(width: layout.step - 8, height: 128, alignment: .top)
                                .scaleEffect(lifted ? 1.07 : 1)
                                .shadow(color: .black.opacity(lifted ? 0.25 : 0), radius: 6, y: 4)
                                .position(layout.position(slot, translation: lifted ? drag?.translation : nil))
                                .animation(lifted ? nil : settle, value: slot)
                                .zIndex(lifted ? 1 : 0)
                        }
                    }
                    .frame(width: layout.width, height: max(layout.height, viewport.size.height), alignment: .topLeading)
                    .coordinateSpace(name: "appGrid")
                }
            }
        }
        .onChange(of: tracking) { active in
            // A cancelled gesture has no onEnded callback.
            if !active && drag != nil { withAnimation(settle) { drag = nil } }
        }
    }

    private func tile(_ app: Item, layout: AppGridLayout) -> some View {
        VStack(spacing: 4) {
            Button {
                if app.available { ws.open(app.url) }
                else { library.problem = "App unavailable. Reconnect its drive or use Repair in Settings." }
            } label: {
                VStack {
                    Image(nsImage: appIcon(app.path)).resizable().frame(width: 64, height: 64)
                    Text(app.name).lineLimit(2)
                }.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .highPriorityGesture(
                DragGesture(minimumDistance: 5, coordinateSpace: .named("appGrid"))
                    .updating($tracking) { _, active, _ in active = true }
                    .onChanged { value in
                        drag = Drag(id: app.id, point: value.location, translation: value.translation)
                    }
                    .onEnded { value in
                        // Commit the preview and remove the pointer translation in one transaction.
                        // GestureState alone can reset before the new order reaches the grid.
                        withAnimation(settle) {
                            drag = nil
                            guard manual, let target = layout.destination(value.location) else { return }
                            var copy = group
                            if copy.moveApp(app.id, to: target) { library.update(copy) }
                        }
                    },
                including: manual && items.count > 1 ? .all : .subviews
            )
            AvailabilityLabel(item: app)
            Button("Remove") {
                var copy = group
                copy.apps.removeAll { $0.id == app.id }
                library.update(copy)
            }.buttonStyle(.link).font(.caption).accessibilityLabel("Remove " + app.name)
        }.help(app.path)
    }
}

// Keep source positions fixed during the gesture so moving neighbors never change the hit test.
struct AppGridLayout {
    let width: CGFloat
    let count: Int
    let row: CGFloat = 144
    var columns: Int { max(1, Int(width / 114)) }
    var step: CGFloat { width / CGFloat(columns) }
    var height: CGFloat { CGFloat((count + columns - 1) / columns) * row }

    func center(_ index: Int) -> CGPoint {
        CGPoint(x: (CGFloat(index % columns) + 0.5) * step, y: (CGFloat(index / columns) + 0.5) * row)
    }

    func position(_ index: Int, translation: CGSize?) -> CGPoint {
        let origin = center(index)
        guard let translation else { return origin }
        return CGPoint(x: origin.x + translation.width, y: origin.y + translation.height)
    }

    func destination(_ point: CGPoint) -> Int? {
        guard count > 0, point.x >= 0, point.x < width, point.y >= 0, point.y < height else { return nil }
        return min(count - 1, Int(point.y / row) * columns + Int(point.x / step))
    }

    func slot(_ index: Int, from: Int?, to: Int?) -> Int {
        guard let from, let to else { return index }
        if from < index && index <= to { return index - 1 }
        if to <= index && index < from { return index + 1 }
        return index
    }
}
