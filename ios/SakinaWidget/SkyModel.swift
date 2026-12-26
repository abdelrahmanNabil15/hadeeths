import Foundation

// What the app wrote for the widgets, read as the Android widgets read it (Sky.kt,
// WidgetSnapshot.kt, KhatmaSnapshot.kt). The formats are described in lib/app/widget_snapshot.dart,
// lib/app/widget_sky.dart and lib/app/khatma_widget_snapshot.dart.

/// Where the app and its widgets share the snapshots.
enum WidgetStore {
  static let group = "group.com.hadeeths.eg"
  static let prayerKey = "snapshot"
  static let khatmaKey = "khatma"

  static func text(_ key: String) -> String? {
    UserDefaults(suiteName: group)?.string(forKey: key)
  }
}

private func moment(_ text: String) -> Date? {
  guard let milliseconds = Double(text) else { return nil }
  return Date(timeIntervalSince1970: milliseconds / 1000)
}

private func fields(_ line: String) -> [String] {
  line.components(separatedBy: "\t")
}

struct PrayerTime {
  let at: Date
  let name: String
  let time: String
}

struct WidgetSnapshot {
  static let header = "hadeeths-widget 1"

  let heading: String
  let thenLabel: String
  let times: [PrayerTime]
  let sky: Sky?

  /// Nil for anything that is not a snapshot of this version. Bad lines are skipped.
  init?(_ text: String?) {
    guard let lines = text?.components(separatedBy: "\n"), lines.count >= 3,
      lines[0] == Self.header
    else { return nil }
    heading = lines[1]
    thenLabel = lines[2]
    let rest = lines.dropFirst(3).map(fields)
    times = rest.compactMap { parts in
      guard parts.count == 3, let at = moment(parts[0]) else { return nil }
      return PrayerTime(at: at, name: parts[1], time: parts[2])
    }.sorted { $0.at < $1.at }
    sky = Sky(rest)
  }

  /// The first time still to come and the one after it.
  func next(after now: Date) -> (next: PrayerTime, then: PrayerTime?)? {
    guard let index = times.firstIndex(where: { $0.at > now }) else { return nil }
    return (times[index], index + 1 < times.count ? times[index + 1] : nil)
  }
}

enum SkyKind: String {
  case prayer, before, fast, iftar, night, eid
}

/// What the widget says between two moments.
struct SkyPeriod {
  let from: Date
  let to: Date
  let arcFrom: Date
  let kind: SkyKind
  let day: Int
  let of: Int
  let heading: String
  /// Empty: count down to `to`.
  let main: String
  /// Empty: the next prayer.
  let footer: String
  let caption: String

  var countsDown: Bool { main.isEmpty }

  init?(_ p: [String]) {
    guard p.count == 11, p[0] == "sky", let from = moment(p[1]), let to = moment(p[2]),
      let arcFrom = moment(p[3]), let kind = SkyKind(rawValue: p[4]), let day = Int(p[5]),
      let of = Int(p[6])
    else { return nil }
    self.from = from
    self.to = to
    self.arcFrom = arcFrom
    self.kind = kind
    self.day = day
    self.of = of
    heading = p[7]
    main = p[8]
    footer = p[9]
    caption = p[10]
  }

  /// How far along its arc the sun or the moon is, 0 to 1.
  func progress(at now: Date) -> Double {
    let length = max(1, to.timeIntervalSince(arcFrom))
    return min(1, max(0, now.timeIntervalSince(arcFrom) / length))
  }
}

struct RGB {
  let r: Double
  let g: Double
  let b: Double

  init(_ hex: UInt32) {
    r = Double(hex >> 16 & 0xFF) / 255
    g = Double(hex >> 8 & 0xFF) / 255
    b = Double(hex & 0xFF) / 255
  }

  private init(r: Double, g: Double, b: Double) {
    self.r = r
    self.g = g
    self.b = b
  }

  func mixed(with other: RGB, _ t: Double) -> RGB {
    RGB(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t)
  }
}

/// The prayer times that colour the sky, and the periods.
struct Sky {
  private static let minute: TimeInterval = 60

  /// Fajr, sunrise, Dhuhr, Asr, Maghrib, Isha of each day.
  private let days: [[Date]]
  let periods: [SkyPeriod]

  /// Nil without `day` lines: the app sent an ordinary snapshot.
  init?(_ lines: [[String]]) {
    let days = lines.compactMap { parts -> [Date]? in
      guard parts.count == 7, parts[0] == "day" else { return nil }
      let times = parts.dropFirst().compactMap(moment)
      return times.count == 6 ? times : nil
    }
    guard !days.isEmpty else { return nil }
    self.days = days.sorted { $0[0] < $1[0] }
    periods = lines.compactMap(SkyPeriod.init).sorted { $0.from < $1.from }
  }

  /// What to show now: Ramadan and Eid before the ordinary prayer they lie over.
  func period(at now: Date) -> SkyPeriod? {
    let current = periods.filter { now >= $0.from && now < $0.to }
    return current.first { $0.kind != .prayer } ?? current.first
  }

  /// Where the sun is from Fajr to Maghrib, or the moon from Maghrib to Fajr, 0 to 1.
  func arc(at now: Date) -> (sun: Bool, progress: Double) {
    guard let today = days.last(where: { now >= $0[0] }) else { return (false, 0.5) }
    let sun = now < today[4]
    let from = sun ? today[0] : today[4]
    let to = sun ? today[4] : today[0].addingTimeInterval(24 * 60 * Self.minute)
    return (sun, min(1, max(0, now.timeIntervalSince(from) / to.timeIntervalSince(from))))
  }

  /// The five prayers, without sunrise, of the day `prayer` belongs to.
  func prayersOfDay(_ prayer: Date) -> [Date] {
    guard let day = days.first(where: { $0.contains(prayer) }) else { return [] }
    return [day[0]] + day[2...]
  }

  /// The four colours of the sky, from its top to the horizon.
  func colors(at now: Date) -> [RGB] {
    let all = days.flatMap(Self.frames).sorted { $0.0 < $1.0 }
    guard let after = all.firstIndex(where: { $0.0 > now }), after > 0 else { return Self.nightSky }
    let (from, a) = all[after - 1]
    let (to, b) = all[after]
    let t = now.timeIntervalSince(from) / to.timeIntervalSince(from)
    return zip(a, b).map { $0.mixed(with: $1, t) }
  }

  /// 0 by day, 1 when the stars are out.
  func night(at now: Date) -> Double {
    guard let day = days.last(where: { now >= $0[0].addingTimeInterval(-25 * Self.minute) }) else {
      return 1
    }
    let dawn = 1 - now.timeIntervalSince(day[0].addingTimeInterval(-25 * Self.minute)) / (45 * Self.minute)
    let dusk = now.timeIntervalSince(day[4]) / (45 * Self.minute)
    return min(1, max(0, max(dawn, dusk)))
  }

  /// The lanterns are lit from Maghrib until just after Fajr.
  func lanternsLit(at now: Date) -> Bool {
    guard let day = days.last(where: { now >= $0[0] }) else { return true }
    return now >= day[4] || now < day[0].addingTimeInterval(15 * Self.minute)
  }

  private static func frames(_ t: [Date]) -> [(Date, [RGB])] {
    [
      (t[0].addingTimeInterval(-25 * minute), nightSky),
      (t[0].addingTimeInterval(35 * minute), sky(0x0F1A42, 0x2A3568, 0x8A6A86, 0xD08C78)),
      (t[1].addingTimeInterval(5 * minute), sky(0x28497A, 0x5A6F98, 0xD3A99C, 0xF6C590)),
      (
        t[1].addingTimeInterval(t[2].timeIntervalSince(t[1]) / 2),
        sky(0x1E5486, 0x3F72A2, 0xA9C4D6, 0xF0DEC2)
      ),
      (t[2], sky(0x144C85, 0x2C679E, 0x86B2D8, 0xD1E3EE)),
      (t[3], sky(0x20527F, 0x466F98, 0xA7B8C2, 0xEDD1A2)),
      (t[4].addingTimeInterval(-55 * minute), sky(0x25446F, 0x56688F, 0xC79A86, 0xF4B678)),
      (t[4].addingTimeInterval(-4 * minute), sky(0x232B58, 0x58487A, 0xB35F74, 0xF1955A)),
      (t[4].addingTimeInterval(32 * minute), sky(0x0E1534, 0x22284F, 0x4B3D63, 0x8E5A5C)),
      (t[5].addingTimeInterval(10 * minute), nightSky),
    ]
  }

  // The same skies as the app's Home (SkyPalette in home_sky.dart).
  private static let nightSky = sky(0x050A1A, 0x0A1430, 0x141E44, 0x2A2F55)

  private static func sky(_ hex: UInt32...) -> [RGB] { hex.map { RGB($0) } }
}

/// The sky is written in Latin digits; the ordinary times follow the language of the app.
func latinDigits(_ text: String) -> String {
  String(
    text.map { character in
      guard ("٠"..."٩").contains(character), let digit = character.wholeNumberValue else {
        return character
      }
      return Character(String(digit))
    })
}

/// "5:23" of "5:23 PM": under the names of the prayers there is no room for more.
func clockOnly(_ time: String) -> String {
  time.filter { ("0"..."9").contains($0) || $0 == ":" }
}

/// The khatma on one day.
struct KhatmaDay {
  let from: Date
  /// How much of the wird is read, 0 to 1; nil when there is none that day.
  let share: Double?
  let middle: String
  let title: String
  let line: String
}

struct KhatmaSnapshot {
  static let header = "hadeeths-khatma 1"

  /// How much of each juz is read, 0 to 1.
  let juz: [Double]
  let days: [KhatmaDay]

  init?(_ text: String?) {
    guard let lines = text?.components(separatedBy: "\n"), lines.count >= 3,
      lines[0] == Self.header
    else { return nil }
    juz = lines[1].components(separatedBy: ",").compactMap { Double($0) }
      .map { min(1, max(0, $0 / 1000)) }
    days = lines.dropFirst(2).map(fields).compactMap { p in
      guard p.count == 5, let from = moment(p[0]), let share = Double(p[1]) else { return nil }
      return KhatmaDay(
        from: from, share: share < 0 ? nil : min(1, share / 1000), middle: p[2], title: p[3],
        line: p[4])
    }.sorted { $0.from < $1.from }
    if days.isEmpty { return nil }
  }

  /// The last day that has begun; a clock set back shows the first one.
  func day(at now: Date) -> KhatmaDay {
    days.last { $0.from <= now } ?? days[0]
  }

  /// How far up a petal its cloth stands: the same as KhatmaRose.fill in the app.
  static func fill(_ share: Double) -> Double {
    share <= 0 ? 0 : share >= 1 ? 1 : 0.3 + 0.6 * share
  }
}
