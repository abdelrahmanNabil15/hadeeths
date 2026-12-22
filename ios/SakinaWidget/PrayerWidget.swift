import SwiftUI
import WidgetKit

struct PrayerEntry: TimelineEntry {
  let date: Date
  let snapshot: WidgetSnapshot?
}

struct PrayerProvider: TimelineProvider {
  /// The sun and the sky move this often.
  private static let step: TimeInterval = 15 * 60

  /// How far ahead one timeline goes; iOS then asks for the next.
  private static let ahead: TimeInterval = 24 * 60 * 60

  private func load() -> WidgetSnapshot? {
    WidgetSnapshot(WidgetStore.text(WidgetStore.prayerKey))
  }

  func placeholder(in context: Context) -> PrayerEntry {
    PrayerEntry(date: Date(), snapshot: load())
  }

  func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
    completion(PrayerEntry(date: Date(), snapshot: load()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
    let now = Date()
    let snapshot = load()
    let end = now.addingTimeInterval(Self.ahead)
    // Drawn again at each prayer and where a period begins or ends, and as the sun moves.
    var moments: Set<Date> = [now]
    if let snapshot = snapshot {
      moments.formUnion(snapshot.times.map { $0.at })
      for period in snapshot.sky?.periods ?? [] {
        moments.formUnion([period.from, period.to])
        var at = max(period.from, now).addingTimeInterval(Self.step)
        while at < min(period.to, end) {
          moments.insert(at)
          at.addTimeInterval(Self.step)
        }
      }
    }
    let entries = moments.filter { $0 >= now && $0 <= end }.sorted()
      .map { PrayerEntry(date: $0, snapshot: snapshot) }
    completion(Timeline(entries: entries, policy: .after(end)))
  }
}

struct PrayerWidgetView: View {
  let entry: PrayerEntry

  var body: some View {
    let next = entry.snapshot?.next(after: entry.date)
    Group {
      if let snapshot = entry.snapshot, let sky = snapshot.sky,
        let period = sky.period(at: entry.date)
      {
        SkyView(sky: sky, period: period, snapshot: snapshot, now: entry.date)
      } else {
        plain(next)
      }
    }
    .widgetBackground(Color(hex: 0x0B3F33))
    .widgetURL(URL(string: "sakina-widget://prayer"))
  }

  /// What is left when the snapshot has no period for now: the next prayer and the one after it, as on Android.
  @ViewBuilder
  private func plain(_ next: (next: PrayerTime, then: PrayerTime?)?) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      if let next = next, let snapshot = entry.snapshot {
        Text(inOwnDirection(snapshot.heading))
          .font(WidgetFont.cairo(13, 600)).foregroundColor(Color(hex: 0xD6B568))
        Text(inOwnDirection("\(next.next.name)  \(next.next.time)"))
          .font(WidgetFont.cairo(21, 700)).foregroundColor(Color(hex: 0xF7F2E6))
        if let then = next.then {
          Text(inOwnDirection("\(snapshot.thenLabel) \(then.name)  \(then.time)"))
            .font(WidgetFont.cairo(13, 500)).foregroundColor(Color(hex: 0xC4D6CC))
        }
      } else {
        Text(WidgetWords.openApp)
          .font(WidgetFont.cairo(15, 600)).foregroundColor(Color(hex: 0xF7F2E6))
      }
    }
    .lineLimit(2)
    .minimumScaleFactor(0.6)
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .environment(\.layoutDirection, isArabic(entry.snapshot?.heading) ? .rightToLeft : .leftToRight)
  }

  private func isArabic(_ text: String?) -> Bool {
    guard let text = text else { return WidgetWords.arabic }
    return text.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
  }
}

/// The few words that do not come from the app; the same as Android's strings.xml.
enum WidgetWords {
  /// Arabic is the app's own language, for any phone that is not in English.
  static var arabic: Bool { Locale.preferredLanguages.first?.hasPrefix("en") != true }
  static var openApp: String {
    arabic ? "افتح التطبيق لعرض مواقيت الصلاة" : "Open the app to see prayer times"
  }
  static var prayer: String { arabic ? "مواقيت الصلاة" : "Prayer times" }
  static var prayerAbout: String {
    arabic ? "الصلاة التالية ووقتها" : "The next prayer and its time"
  }
  static var khatma: String { arabic ? "الختمة" : "Khatma" }
  static var khatmaAbout: String { arabic ? "ورد اليوم من ختمتك" : "Today's wird of your khatma" }
}

struct PrayerWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "PrayerWidget", provider: PrayerProvider()) {
      PrayerWidgetView(entry: $0)
    }
    .configurationDisplayName(WidgetWords.prayer)
    .description(WidgetWords.prayerAbout)
    .supportedFamilies([.systemSmall, .systemMedium])
    .contentMarginsDisabled()
  }
}
