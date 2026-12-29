import SwiftUI
import WidgetKit

struct KhatmaEntry: TimelineEntry {
  let date: Date
  let khatma: KhatmaSnapshot?
}

struct KhatmaProvider: TimelineProvider {
  private func load() -> KhatmaSnapshot? {
    KhatmaSnapshot(WidgetStore.text(WidgetStore.khatmaKey))
  }

  func placeholder(in context: Context) -> KhatmaEntry {
    KhatmaEntry(date: Date(), khatma: load())
  }

  func getSnapshot(in context: Context, completion: @escaping (KhatmaEntry) -> Void) {
    completion(KhatmaEntry(date: Date(), khatma: load()))
  }

  /// A new wird at each midnight the app has written; the app reloads it when it is left.
  func getTimeline(in context: Context, completion: @escaping (Timeline<KhatmaEntry>) -> Void) {
    let now = Date()
    let khatma = load()
    let coming = khatma?.days.map { $0.from }.filter { $0 > now } ?? []
    completion(
      Timeline(
        entries: ([now] + coming).map { KhatmaEntry(date: $0, khatma: khatma) }, policy: .never))
  }
}

/// The khatma as on the app's Home: its flower of thirty petals in the ring of today's wird.
struct KhatmaWidgetView: View {
  @Environment(\.colorScheme) private var scheme
  let entry: KhatmaEntry

  var body: some View {
    let look = scheme == .dark ? Look.dark : Look.light
    let day = entry.khatma?.day(at: entry.date)
    VStack(spacing: 2) {
      ZStack {
        Canvas { context, size in
          draw(context, size, look, share: day?.share, juz: entry.khatma?.juz ?? [])
        }
        Text(day?.middle ?? "")
          .font(WidgetFont.cairo(25, 800)).foregroundColor(look.ink)
          .minimumScaleFactor(0.5).lineLimit(1).frame(width: 40)
      }
      .aspectRatio(1, contentMode: .fit)
      Text(inOwnDirection(day?.title ?? WidgetWords.khatma))
        .font(WidgetFont.cairo(14.5, 700)).foregroundColor(look.ink)
      Text(inOwnDirection(day?.line ?? ""))
        .font(WidgetFont.cairo(11.5, 600)).foregroundColor(look.quiet)
    }
    .lineLimit(1)
    .minimumScaleFactor(0.8)
    .padding(.horizontal, 12)
    .padding(.vertical, 10)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .environment(\.layoutDirection, .leftToRight)
    .widgetBackground(look.card)
    .widgetURL(URL(string: "sakina-widget://khatma"))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(day?.title ?? WidgetWords.khatma)\n\(day?.line ?? "")")
  }

  private func draw(
    _ c: GraphicsContext, _ size: CGSize, _ look: Look, share: Double?, juz: [Double]
  ) {
    var c = c
    // Drawn on a circle of radius 56 about the middle.
    let scale = min(size.width, size.height) / 112
    c.translateBy(x: size.width / 2, y: size.height / 2)
    c.scaleBy(x: scale, y: scale)
    if let share = share {
      let ring = Path(ellipseIn: CGRect(x: -53, y: -53, width: 106, height: 106))
      c.stroke(ring, with: .color(look.track), lineWidth: 5)
      if share > 0 {
        let arc = Path { p in
          p.addArc(
            center: .zero, radius: 53, startAngle: .degrees(-90),
            endAngle: .degrees(-90 + 360 * share), clockwise: false)
        }
        c.stroke(arc, with: .color(look.ring), style: StrokeStyle(lineWidth: 5, lineCap: .round))
      }
    }
    let r: CGFloat = 47
    let foot = r * 0.56
    let tip = r * 0.97
    let petal = leaf(foot, tip, r * 0.087)
    let heart = leaf(r * 0.68, r * 0.87, r * 0.03)
    for i in 0..<30 {
      let share = i < juz.count ? juz[i] : 0
      let color = look.cloth[i % look.cloth.count]
      var c = c
      c.rotate(by: .degrees(-90 + (Double(i) + 0.5) * 12))
      c.fill(petal, with: .color(look.petal.opacity(0.55)))
      if share >= 1 {
        c.fill(petal, with: .color(color))
        c.fill(heart, with: .color(look.gold))
      } else if share > 0 {
        c.fill(petal, with: .color(color.opacity(0.3)))
        var clipped = c
        clipped.clip(to: petal)
        let reach = foot + (tip - foot) * CGFloat(KhatmaSnapshot.fill(share))
        clipped.fill(
          Path(ellipseIn: CGRect(x: -reach, y: -reach, width: 2 * reach, height: 2 * reach)),
          with: .color(color))
      }
      c.stroke(petal, with: .color(share > 0 ? look.gold : look.petal), lineWidth: 0.7)
    }
    let inner = r * 0.5
    c.stroke(
      Path(ellipseIn: CGRect(x: -inner, y: -inner, width: 2 * inner, height: 2 * inner)),
      with: .color(look.gold), lineWidth: 0.9)
  }

  /// A petal pointing right, from `foot` to `tip`.
  private func leaf(_ foot: CGFloat, _ tip: CGFloat, _ half: CGFloat) -> Path {
    let length = tip - foot
    return Path { p in
      p.move(to: CGPoint(x: foot, y: 0))
      p.addCurve(
        to: CGPoint(x: tip, y: 0), control1: CGPoint(x: foot + length * 0.15, y: half),
        control2: CGPoint(x: foot + length * 0.55, y: half * 1.5))
      p.addCurve(
        to: CGPoint(x: foot, y: 0), control1: CGPoint(x: foot + length * 0.55, y: -half * 1.5),
        control2: CGPoint(x: foot + length * 0.15, y: -half))
      p.closeSubpath()
    }
  }
}

/// Colours of the app in light and dark (ClothColors and the colour scheme).
private struct Look {
  let card, ink, quiet, ring, track, petal, gold: Color
  let cloth: [Color]

  static let light = Look(
    card: Color(hex: 0xFFFEFA), ink: Color(hex: 0x1D211E), quiet: Color(hex: 0x5C5F56),
    ring: Color(hex: 0x0B4A3A), track: Color(hex: 0xE9E0CB), petal: Color(hex: 0xD9CFB6),
    gold: Color(hex: 0xD9A648),
    cloth: [Color(hex: 0xA5352A), Color(hex: 0x23405F), Color(hex: 0x2F7257)])
  static let dark = Look(
    card: Color(hex: 0x171F1C), ink: Color(hex: 0xF3EEE2), quiet: Color(hex: 0xA9AEA5),
    ring: Color(hex: 0x7FD3B0), track: Color(hex: 0x2D3833), petal: Color(hex: 0x3A463F),
    gold: Color(hex: 0xC4963F),
    cloth: [Color(hex: 0xB5463B), Color(hex: 0x3B6592), Color(hex: 0x3A8A69)])
}

struct KhatmaWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "KhatmaWidget", provider: KhatmaProvider()) {
      KhatmaWidgetView(entry: $0)
    }
    .configurationDisplayName(WidgetWords.khatma)
    .description(WidgetWords.khatmaAbout)
    .supportedFamilies([.systemSmall])
    .contentMarginsDisabled()
  }
}
