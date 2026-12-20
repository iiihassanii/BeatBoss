import SwiftUI
import UIKit
import WidgetKit

private struct VinylEntry: TimelineEntry {
    let date: Date
    let playback: VinylPlayback?
}

private struct VinylProvider: TimelineProvider {
    func placeholder(in context: Context) -> VinylEntry { VinylEntry(date: Date(), playback: nil) }

    private func current() -> VinylEntry {
        let now = Date()
        let value = VinylWidgetStore.load()
        let fresh = value.flatMap { now.timeIntervalSince($0.updatedAt) < 6 * 3600 ? $0 : nil }
        return VinylEntry(date: now, playback: fresh)
    }

    func getSnapshot(in context: Context, completion: @escaping (VinylEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VinylEntry>) -> Void) {
        let entry = current()
        var entries = [entry]
        if let updatedAt = entry.playback?.updatedAt {
            entries.append(VinylEntry(date: updatedAt.addingTimeInterval(6 * 3600), playback: nil))
        }
        completion(Timeline(entries: entries, policy: .never))
    }
}

private struct VinylFace: View {
    let entry: VinylEntry
    let snapshotsAvailable: Bool

    private var playback: VinylPlayback? { entry.playback }
    private var status: String {
        if let playback = playback { return playback.isPlaying ? "Last playing" : "Last paused" }
        return snapshotsAvailable ? "Play in Widget Lab" : VinylWidgetStore.unavailableMessage
    }

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, max(0, geometry.size.height - 39))
            VStack(spacing: 4) {
                record(size).frame(width: size, height: size)
                VStack(spacing: 1) {
                    Text(playback?.title ?? "BeatBoss Vinyl")
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    Text(playback.map { "\($0.artist) • \(status)" } ?? status)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([playback?.title ?? "BeatBoss Vinyl", playback?.artist, status]
                    .compactMap { $0 }.joined(separator: ", "))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func record(_ size: CGFloat) -> some View {
        ZStack {
            ZStack {
                Circle().fill(Color(red: 0.06, green: 0.07, blue: 0.08))
                if let cover = playback?.cover, let image = UIImage(data: cover) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: size * 0.62, height: size * 0.62)
                        .clipShape(Circle())
                }
                ForEach(0..<4) { ring in
                    Circle().strokeBorder(.white.opacity(ring == 0 ? 0.36 : 0.16), lineWidth: 0.7)
                        .padding(size * (0.025 + CGFloat(ring) * 0.043))
                }
                if playback?.cover == nil {
                    Circle().fill(Color(red: 0.28, green: 0.23, blue: 0.33))
                        .frame(width: size * 0.28)
                }
                Circle().fill(.white.opacity(0.85)).frame(width: max(2, size * 0.04))
            }
            .frame(width: size * 0.90, height: size * 0.90)
            .offset(x: -size * 0.045)

            Path { path in
                path.move(to: CGPoint(x: size * 0.88, y: size * 0.13))
                path.addLine(to: CGPoint(x: size * 0.82, y: size * 0.49))
                path.addLine(to: CGPoint(x: size * 0.70, y: size * 0.63))
            }
            .stroke(Color(red: 0.81, green: 0.83, blue: 0.86), style: StrokeStyle(lineWidth: max(2, size * 0.027), lineCap: .round, lineJoin: .round))
            Circle().fill(Color(red: 0.64, green: 0.67, blue: 0.73))
                .frame(width: size * 0.12)
                .position(x: size * 0.88, y: size * 0.13)
            Capsule().fill(Color(red: 0.80, green: 0.82, blue: 0.86))
                .frame(width: size * 0.12, height: size * 0.046)
                .rotationEffect(.degrees(-47))
                .position(x: size * 0.70, y: size * 0.63)
        }
        .accessibilityHidden(true)
    }
}

@main
struct BeatBossVinylWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: VinylWidgetStore.kind, provider: VinylProvider()) { entry in
            let face = VinylFace(entry: entry, snapshotsAvailable: VinylWidgetStore.snapshotURL() != nil)
            if #available(iOS 17.0, *) {
                face.containerBackground(for: .widget) { Color.clear }
            } else {
                face.padding(12)
            }
        }
        .configurationDisplayName("BeatBoss Vinyl")
        .description("A static vinyl snapshot from BeatBoss Widget Lab. Updates are scheduled by iOS.")
        .supportedFamilies([.systemSmall])
    }
}
