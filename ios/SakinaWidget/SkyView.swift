import SwiftUI
import WidgetKit

/// One of the five under the ordinary sky.
struct SkyPrayer {
  let name: String
  let time: String
  let past: Bool
  let next: Bool
}

/// The sky, as SkyPainter.kt paints it on Android: the sun on its arc from Fajr to Maghrib (the moon
/// until Fajr), the skyline and the five prayers; in Ramadan lanterns that light at Maghrib and a bead
/// for each fast.
struct SkyView: View {
  let sky: Sky
  let period: SkyPeriod
  let snapshot: WidgetSnapshot
  let now: Date

  private var ordinary: Bool { period.kind == .prayer }
  private var nextPrayer: PrayerTime? { snapshot.next(after: now)?.next }

  /// "Then Dhuhr 12:02 PM".
  private var following: String {
    snapshot.next(after: now)?.then
      .map { "\(snapshot.thenLabel) \($0.name) \(latinDigits($0.time))" } ?? ""
  }

  private var prayers: [SkyPrayer] {
    guard ordinary else { return [] }
    return sky.prayersOfDay(period.to).compactMap { at in
      snapshot.times.first { $0.at == at }.map {
        SkyPrayer(
          name: $0.name, time: clockOnly(latinDigits($0.time)), past: at < period.to,
          next: at == period.to)
      }
    }
  }

  private var spoken: [String] {
    ordinary
      ? [period.caption, following] : [period.caption, period.heading, period.main, footer]
  }

  private var footer: String {
    if !period.footer.isEmpty { return period.footer }
    return nextPrayer.map { "\($0.name) \(latinDigits($0.time))" } ?? ""
  }

  var body: some View {
    GeometryReader { proxy in
      let scene = SkyScene(size: proxy.size, sky: sky, period: period, footer: footer,
        caption: ordinary ? following : period.caption, prayers: prayers, now: now)
      ZStack {
        Canvas { context, _ in scene.draw(in: context) }
          .accessibilityHidden(true)
        if period.countsDown {
          countdown
            .font(.system(size: scene.countSize, weight: .bold).monospacedDigit())
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: proxy.size.width - 60)
        }
      }
      .frame(width: proxy.size.width, height: proxy.size.height)
    }
    // The scene is drawn by hand, the same way round in both languages; digits are Western.
    .environment(\.layoutDirection, .leftToRight)
    .environment(\.locale, Locale(identifier: "en_US"))
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      spoken.filter { !$0.isEmpty }.joined(separator: "\n"))
  }

  private var countdown: Text {
    if #available(iOS 16.0, *) {
      // Stops at zero by itself, should the next entry be late.
      return Text(timerInterval: now...max(now, period.to), countsDown: true)
    }
    return Text(period.to, style: .timer)
  }
}

struct SkyScene {
  let w: CGFloat
  let h: CGFloat
  let sky: Sky
  let period: SkyPeriod
  let footer: String
  let caption: String
  let prayers: [SkyPrayer]
  let now: Date
  private let wide: Bool
  private let u: CGFloat
  private let dark: Double
  private let lit: Double
  /// On a lower widget their names would be too small to read: the one after next is named instead.
  private let five: Bool
  private let ground: CGFloat

  init(
    size: CGSize, sky: Sky, period: SkyPeriod, footer: String, caption: String,
    prayers: [SkyPrayer], now: Date
  ) {
    w = max(1, size.width)
    h = max(1, size.height)
    self.sky = sky
    self.period = period
    self.footer = footer
    self.caption = caption
    self.prayers = prayers
    self.now = now
    wide = w >= 250
    u = min(1.6, max(0.6, min(h / 170, w / (wide ? 340 : 170))))
    dark = sky.night(at: now)
    lit = sky.lanternsLit(at: now) ? 1 : 0
    five = period.kind == .prayer && wide && h >= 140
    ground = h - (five ? 36 : 24) * u
  }

  /// The size of the countdown laid over the middle.
  var countSize: CGFloat { (wide ? 38 : 27) * u }

  func draw(in c: GraphicsContext) {
    let colors = sky.colors(at: now).map { Color($0) }
    c.fill(
      Path(CGRect(x: 0, y: 0, width: w, height: h)),
      with: .linearGradient(
        Gradient(stops: zip(colors, [0, 0.5, 0.82, 1]).map { .init(color: $0, location: $1) }),
        startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
    if dark > 0.02 { stars(c) }
    glow(c, w / 2, h / 2, w * 0.45, Color(hex: 0x0A1430), 0.4)
    if period.kind == .eid { glow(c, w / 2, ground, 96 * u, Palette.flame, 0.75) }
    skyline(c)
    if period.kind != .eid && period.kind != .before { arc(c) }
    switch period.kind {
    case .eid: bunting(c)
    case .before: countdownLanterns(c)
    case .prayer: break
    default: cornerLanterns(c)
    }
    foot(c)
    words(c)
  }

  // MARK: Sky

  private func stars(_ c: GraphicsContext) {
    for i in 0..<46 {
      let n = CGFloat(i)
      let x = (n * 97.3).truncatingRemainder(dividingBy: w)
      let y = (n * n * 13.7 + n * 31).truncatingRemainder(dividingBy: h * 0.72)
      let r = 0.5 + CGFloat(i * 7 % 5) * 0.17
      c.fill(circle(x, y, r), with: .color(.white.opacity(dark * (0.35 + Double(i * 3 % 7) * 0.09))))
    }
  }

  private func skyline(_ c: GraphicsContext) {
    var path = Path()
    var windows = Path()
    var x: CGFloat = 0
    var i = 0
    while x < w {
      let width = CGFloat(9 + i * 7 % 11) * u
      let height = CGFloat(4 + i * 13 % 11) * u
      path.addRect(CGRect(x: x, y: ground - height, width: width, height: h - ground + height))
      if i % 2 == 1 {
        windows.addRect(
          CGRect(x: x + width / 2, y: ground - height + 3 * u, width: 1.6 * u, height: 2.2 * u))
      }
      x += width
      i += 1
    }
    let color = GraphicsContext.Shading.color(
      Color(RGB(0x1B3D5C).mixed(with: RGB(0x050914), dark)))
    // Filled one by one: shapes that overlap in a single path could cancel each other out.
    c.fill(path, with: color)
    for (dx, r) in [(0, 8.5), (-16, 5), (16, 5)] as [(CGFloat, CGFloat)] {
      c.fill(dome(w / 2 + dx * u, r * u), with: color)
    }
    let aside = (wide ? 80 : 52) * u
    let tall = (wide ? 34 : 27) * u
    minaret(c, w / 2 - aside, tall, color)
    minaret(c, w / 2 + aside, tall, color)
    if wide {
      c.fill(dome(w * 0.13, 6.5 * u), with: color)
      c.fill(dome(w * 0.87, 6.5 * u), with: color)
    }
    c.fill(Path(CGRect(x: 0, y: ground - 0.5, width: w, height: h - ground + 0.5)), with: color)
    c.fill(windows, with: .color(Palette.flame.opacity(dark * 0.9)))
  }

  private func dome(_ x: CGFloat, _ r: CGFloat) -> Path {
    Path { p in
      p.move(to: CGPoint(x: x - r, y: ground))
      p.addLine(to: CGPoint(x: x - r, y: ground - r * 0.7))
      p.addQuadCurve(
        to: CGPoint(x: x, y: ground - r * 2.1),
        control: CGPoint(x: x - r * 1.05, y: ground - r * 1.35))
      p.addQuadCurve(
        to: CGPoint(x: x + r, y: ground - r * 0.7),
        control: CGPoint(x: x + r * 1.05, y: ground - r * 1.35))
      p.addLine(to: CGPoint(x: x + r, y: ground))
      p.closeSubpath()
    }
  }

  private func minaret(
    _ c: GraphicsContext, _ x: CGFloat, _ tall: CGFloat, _ color: GraphicsContext.Shading
  ) {
    let blocks: [(CGFloat, CGFloat, CGFloat)] = [
      (2.4, 0, 0.62), (3.8, 0.62, 0.66), (2, 0.66, 0.86), (3, 0.86, 0.9),
    ]
    for (half, from, to) in blocks {
      c.fill(
        Path(
          CGRect(
            x: x - half * u, y: ground - tall * to, width: 2 * half * u, height: tall * (to - from) + 0.3)),
        with: color)
    }
    c.fill(
      polygon([(x - 3 * u, ground - tall * 0.9), (x, ground - tall), (x + 3 * u, ground - tall * 0.9)]),
      with: color)
  }

  // MARK: Sun and moon

  private func arc(_ c: GraphicsContext) {
    let rx = w / 2 - (wide ? 28 : 19) * u
    let base = ground - (wide ? 16 : 34) * u
    let ry = base - (wide ? 24 : 26) * u
    // From the right horizon to the left one.
    func point(_ t: Double) -> CGPoint {
      CGPoint(x: w / 2 + rx * CGFloat(cos(.pi * t)), y: base - ry * CGFloat(sin(.pi * t)))
    }
    let ordinary = period.kind == .prayer ? sky.arc(at: now) : nil
    let done = ordinary?.progress ?? (period.kind == .iftar ? 1 : period.progress(at: now))
    let sun = ordinary?.sun ?? (period.kind != .night)
    var dot = done + 0.02
    while dot < 1 {
      let p = point(dot)
      c.fill(circle(p.x, p.y, 1.2 * u), with: .color(.white.opacity(0.55)))
      dot += Double(6 * u / (.pi * (rx + ry) / 2))
    }
    var path = Path()
    path.move(to: point(0))
    for step in 1...60 { path.addLine(to: point(done * Double(step) / 60)) }
    c.stroke(
      path, with: .color(sun ? Palette.flame : Color(hex: 0xE9E2FF)),
      style: StrokeStyle(lineWidth: 3.4 * u, lineCap: .round, lineJoin: .round))
    if period.kind == .iftar { return }
    let p = point(done)
    let r = (wide ? 8.5 : 7) * u
    if sun {
      glow(c, p.x, p.y, r * 3.2, Palette.flame, 0.85)
      c.fill(circle(p.x, p.y, r + 0.8), with: .color(.white))
      c.fill(circle(p.x, p.y, r - 0.6), with: .color(Color(hex: 0xFFE9B0)))
    } else {
      moon(c, p.x, p.y, r)
    }
  }

  /// The moon as it looks that night: from its lit limb to the ellipse of its edge.
  private func moon(_ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
    glow(c, x, y, r * 3, Palette.moon, 0.42)
    c.fill(circle(x, y, r), with: .color(Color(hex: 0x46507A).opacity(0.75)))
    let age = min(1, max(0, Double(period.day) / 29.53))
    let side: CGFloat = age < 0.5 ? 1 : -1
    let edge = CGFloat(cos(2 * .pi * age))
    var points: [(CGFloat, CGFloat)] = []
    for step in 0...24 {
      let a = -Double.pi / 2 + .pi * Double(step) / 24
      points.append((x + side * r * CGFloat(cos(a)), y + r * CGFloat(sin(a))))
    }
    for step in 0...24 {
      let a = Double.pi / 2 - .pi * Double(step) / 24
      points.append((x + side * edge * r * CGFloat(cos(a)), y + r * CGFloat(sin(a))))
    }
    c.fill(polygon(points), with: .color(Palette.moon))
  }

  // MARK: Lanterns and bunting

  private func cornerLanterns(_ c: GraphicsContext) {
    guard wide else {
      lantern(c, 20 * u, 8 * u, 16 * u, lit, 0)
      lantern(c, w - 20 * u, 8 * u, 16 * u, lit, 2)
      return
    }
    lantern(c, 34 * u, 30 * u, 24 * u, lit, 0)
    lantern(c, 62 * u, 10 * u, 19 * u, lit, 1)
    lantern(c, w - 34 * u, 30 * u, 24 * u, lit, 2)
    lantern(c, w - 62 * u, 10 * u, 19 * u, lit, 0)
  }

  /// One lantern for each of the last days; those that have passed are lit.
  private func countdownLanterns(_ c: GraphicsContext) {
    guard period.of > 0 else { return }
    let count = max(2, wide ? period.of : period.of / 2)
    let litCount = (period.of - period.day) * count / period.of
    let side = 24 * u
    for i in 0..<count {
      let t = CGFloat(i) / CGFloat(count - 1)
      let sag = (8 + 14 * sin(.pi * t)) * u
      lantern(
        c, w - side - t * (w - 2 * side), sag, (wide ? 17 : 14) * u, i < litCount ? 1 : 0, i % 3)
    }
  }

  private func lantern(
    _ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ light: Double, _ hue: Int
  ) {
    if light > 0 { glow(c, x, y + s * 0.62, s * 2.1, Palette.flame, 0.85 * light) }
    let gold = GraphicsContext.Shading.color(Palette.gold)
    line(c, x, 0, x, y, Palette.gold.opacity(0.75), 1)
    c.fill(
      Path { p in
        p.move(to: CGPoint(x: x - s * 0.34, y: y + s * 0.36))
        p.addQuadCurve(
          to: CGPoint(x: x, y: y + s * 0.02), control: CGPoint(x: x - s * 0.26, y: y + s * 0.12))
        p.addQuadCurve(
          to: CGPoint(x: x + s * 0.34, y: y + s * 0.36),
          control: CGPoint(x: x + s * 0.26, y: y + s * 0.12))
        p.closeSubpath()
      }, with: gold)
    func shape(_ points: [(CGFloat, CGFloat)]) -> Path {
      polygon(points.map { (x + $0.0 * s, y + $0.1 * s) })
    }
    let body = shape([
      (-0.36, 0.4), (0.36, 0.4), (0.46, 0.68), (0.28, 1.06), (-0.28, 1.06), (-0.46, 0.68),
    ])
    let pane = shape([
      (-0.12, 0.4), (0.12, 0.4), (0.17, 0.7), (0.09, 1.06), (-0.09, 1.06), (-0.17, 0.7),
    ])
    c.fill(body, with: .color(Color(Palette.cloth[hue].mixed(with: RGB(0xFFD27A), light * 0.8))))
    c.fill(
      pane,
      with: .color(
        Color(Palette.cream.mixed(with: RGB(0xFFF6CF), light)).opacity(0.45 + 0.55 * light)))
    c.stroke(body, with: .color(Color(hex: 0xE7BC62)), lineWidth: 1.1)
    c.fill(
      Path(CGRect(x: x - s * 0.32, y: y + s * 1.07, width: s * 0.64, height: s * 0.13)), with: gold)
    c.fill(circle(x, y + s * 1.29, s * 0.07), with: gold)
  }

  private func bunting(_ c: GraphicsContext) {
    let count = wide ? 19 : 9
    let step = w / CGFloat(count)
    func y(_ x: CGFloat) -> CGFloat { (6 + 12 * sin(.pi * x / w)) * u }
    for i in 0..<count {
      let x = CGFloat(i) * step
      let tip = x + step / 2
      c.fill(
        polygon([(x + 1, y(x)), (x + step - 1, y(x + step)), (tip, y(tip) + 21 * u)]),
        with: .color(Palette.flags[i % Palette.flags.count]))
      c.fill(
        circle(tip, y(tip) + 8 * u, 2.1 * u),
        with: .color(Palette.flags[(i + 1) % Palette.flags.count]))
      line(c, x, y(x), x + step, y(x + step), Palette.gold, 1)
    }
  }

  // MARK: Words

  /// Under the skyline: the five prayers, a bead for each fast, or a line of text.
  private func foot(_ c: GraphicsContext) {
    let y = (ground + h) / 2 + 1
    if period.kind == .before || period.kind == .eid {
      write(c, footer, y, WidgetFont.cairo(12 * min(u, 1.2), 600), .white)
      return
    }
    if five {
      fivePrayers(c)
      return
    }
    guard wide, period.of > 1 else {
      write(c, caption, y, WidgetFont.cairo(11.5 * u, 700), Color(hex: 0xFFE3A0))
      return
    }
    let pad: CGFloat = 20
    let step = (w - 2 * pad) / CGFloat(period.of - 1)
    line(c, pad - 6, y, w - pad + 6, y, .white.opacity(0.2), 0.8)
    for i in 1...period.of {
      let x = w - pad - CGFloat(i - 1) * step
      let today = i == period.day
      let r = (today ? 4.6 : 3) * min(u, 1.3)
      if today { glow(c, x, y, 13, Palette.flame, 0.9) }
      let bead = polygon([(x, y - r * 1.35), (x + r, y), (x, y + r * 1.35), (x - r, y)])
      if i <= period.day {
        c.fill(bead, with: .color(today ? Color(hex: 0xFFE3A0) : Color(hex: 0xE3B04F)))
      } else {
        c.stroke(bead, with: .color(.white.opacity(0.5)), lineWidth: 0.9)
      }
    }
  }

  /// From the right in Arabic, from the left otherwise; the coming one in gold.
  private func fivePrayers(_ c: GraphicsContext) {
    let rightToLeft = prayers.contains { prayer in
      prayer.name.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
    }
    let column = (w - 24) / 5
    let size = 10.5 * min(u, 1.3)
    let gap = 7 * min(u, 1.3)
    let y = (ground + h) / 2 - 1
    for (i, prayer) in prayers.enumerated() {
      let x = 12 + column * (CGFloat(rightToLeft ? 4 - i : i) + 0.5)
      let color = prayer.next ? Color(hex: 0xFFE3A0) : Color.white.opacity(prayer.past ? 0.65 : 1)
      let font = WidgetFont.cairo(size, prayer.next ? 700 : 600)
      write(c, prayer.name, y - gap, font, color, room: column - 4, x: x)
      write(c, prayer.time, y + gap, font, color, room: column - 4, x: x)
    }
  }

  private func words(_ c: GraphicsContext) {
    let mid = h / 2
    let k = (wide ? 14 : 12) * u
    if period.countsDown {
      write(c, period.heading, mid - countSize * 0.5 - k * 0.62, WidgetFont.cairo(k, 600), .white)
      write(c, footer, mid + countSize * 0.5 + k * 0.42, WidgetFont.cairo(k * 0.9, 600), .white)
      return
    }
    let size = (wide ? 38 : 25) * u
    let head: CGFloat = period.kind == .before ? 0.86 : 0.74
    write(c, period.heading, mid - size * head - k * 0.3, WidgetFont.cairo(k, 600), .white)
    write(
      c, period.main, mid + 2, WidgetFont.amiri(size), Palette.warm,
      room: wide ? w - 150 * u : w - 46 * u)
  }

  /// `text` centred on `y`, smaller when it would not fit.
  private func write(
    _ c: GraphicsContext, _ text: String, _ y: CGFloat, _ font: Font, _ color: Color,
    room: CGFloat? = nil, x: CGFloat? = nil
  ) {
    guard !text.isEmpty else { return }
    var c = c
    let words = c.resolve(Text(inOwnDirection(text)).font(font).foregroundColor(color))
    let size = words.measure(in: CGSize(width: 2000, height: 400))
    let fit = min(1, (room ?? w - 60) / max(1, size.width))
    c.addFilter(.shadow(color: .black.opacity(0.4), radius: 1.5, y: 1))
    c.translateBy(x: x ?? w / 2, y: y)
    c.scaleBy(x: fit, y: fit)
    c.draw(words, at: .zero, anchor: .center)
  }

  // MARK: Shapes

  private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
  }

  private func polygon(_ points: [(CGFloat, CGFloat)]) -> Path {
    Path { p in
      p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
      p.closeSubpath()
    }
  }

  private func line(
    _ c: GraphicsContext, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat,
    _ color: Color, _ width: CGFloat
  ) {
    c.stroke(
      Path { p in
        p.move(to: CGPoint(x: x1, y: y1))
        p.addLine(to: CGPoint(x: x2, y: y2))
      }, with: .color(color), lineWidth: width)
  }

  private func glow(
    _ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color, _ alpha: Double
  ) {
    c.fill(
      circle(x, y, r),
      with: .radialGradient(
        Gradient(stops: [
          .init(color: color.opacity(alpha), location: 0),
          .init(color: color.opacity(alpha * 0.4), location: 0.4),
          .init(color: color.opacity(0), location: 1),
        ]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
  }
}
