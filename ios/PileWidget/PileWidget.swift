import SwiftUI
import WidgetKit

@main
struct PileWidget: Widget {
  static let kind = "PileWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: Self.kind, provider: PileProvider()) { entry in
      PileWidgetView(entry: entry)
    }
    .configurationDisplayName("widget_name")
    .description("widget_description")
    .supportedFamilies([.systemSmall, .systemMedium])
    .contentMarginsDisabledIfAvailable()
  }
}

struct PileCard: Decodable {
  struct LongestBook: Decodable {
    let title: String
    let color: UInt32
    let ink: UInt32
    let since: String
    let link: URL
  }

  struct Pile: Decodable {
    let books: String
    let height: String
  }

  let unlocked: Bool
  let locked: String
  let lockedLink: URL
  let empty: String
  let pileLink: URL
  let dayZero: String
  let dayOne: String
  let dayOther: String
  let book: LongestBook?
  let pile: Pile?

  static let group = "group.com.filloft.gongbook"

  static func load() -> PileCard? {
    guard
      let json = UserDefaults(suiteName: group)?.string(forKey: "pile_card"),
      let card = try? JSONDecoder().decode(PileCard.self, from: Data(json.utf8))
    else { return nil }
    return card
  }

  static func loadPicture() -> UIImage? {
    FileManager.default
      .containerURL(forSecurityApplicationGroupIdentifier: group)
      .map { $0.appendingPathComponent("home_widget/pile_picture.png").path }
      .flatMap(UIImage.init(contentsOfFile:))
  }

  func days(of book: LongestBook, on date: Date) -> String {
    switch DayCount.between(book.since, and: date) {
    case 0: return dayZero
    case 1: return dayOne
    case let days: return dayOther.replacingOccurrences(of: "#", with: "\(days)")
    }
  }
}

enum DayCount {
  static var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .current
    return calendar
  }

  static func between(_ since: String, and date: Date) -> Int {
    let parts = since.split(separator: "-").compactMap { Int($0) }
    guard
      parts.count == 3,
      let start = calendar.date(
        from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    else { return 0 }
    let days = calendar.dateComponents(
      [.day], from: start, to: calendar.startOfDay(for: date)
    ).day
    return max(0, days ?? 0)
  }

  static func midnights(after date: Date, count: Int) -> [Date] {
    let today = calendar.startOfDay(for: date)
    return (1...count).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
  }
}

struct PileEntry: TimelineEntry {
  let date: Date
  let card: PileCard?
  let picture: UIImage?
}

struct PileProvider: TimelineProvider {
  static let daysAhead = 14

  func placeholder(in context: Context) -> PileEntry {
    PileEntry(date: Date(), card: nil, picture: nil)
  }

  func getSnapshot(in context: Context, completion: @escaping (PileEntry) -> Void) {
    completion(PileEntry(date: Date(), card: .load(), picture: PileCard.loadPicture()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<PileEntry>) -> Void) {
    let card = PileCard.load()
    let picture = PileCard.loadPicture()
    let now = Date()
    let days = [now] + DayCount.midnights(after: now, count: Self.daysAhead)
    completion(
      Timeline(
        entries: days.map { PileEntry(date: $0, card: card, picture: picture) },
        policy: .atEnd))
  }
}

struct PileWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: PileEntry

  var body: some View {
    switch entry.card {
    case let card? where !card.unlocked:
      MessageView(symbol: "lock.fill", text: Text(verbatim: card.locked))
        .widgetURL(card.lockedLink)
    case let card?:
      if family == .systemMedium, let pile = card.pile {
        PileView(pile: pile, picture: entry.picture).widgetURL(card.pileLink)
      } else if family != .systemMedium, let book = card.book {
        BookView(book: book, days: card.days(of: book, on: entry.date))
          .widgetURL(book.link)
      } else {
        MessageView(symbol: "books.vertical", text: Text(verbatim: card.empty))
          .widgetURL(card.pileLink)
      }
    case nil:
      MessageView(symbol: "books.vertical", text: Text("widget_unopened"))
    }
  }
}

struct BookView: View {
  let book: PileCard.LongestBook
  let days: String

  var body: some View {
    CoverText(title: book.title, days: days, ink: Color(argb: book.ink))
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .widgetBackground(
        Color(argb: book.color).overlay(alignment: .leading) {
          Color.black.opacity(0.12).frame(width: 8).padding(.leading, 8)
        })
  }
}

struct CoverText: View {
  @Environment(\.keepsBackground) private var keepsBackground
  let title: String
  let days: String
  let ink: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(verbatim: title)
        .font(.system(.subheadline, design: .serif))
        .lineLimit(3)
      Spacer(minLength: 0)
      Text(verbatim: days)
        .font(.system(.title2, design: .serif).weight(.semibold))
        .lineLimit(2)
        .minimumScaleFactor(0.6)
    }
    .foregroundColor(keepsBackground ? ink : .primary)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(EdgeInsets(top: 16, leading: 24, bottom: 16, trailing: 16))
  }
}

struct PileView: View {
  let pile: PileCard.Pile
  let picture: UIImage?

  var body: some View {
    HStack(alignment: .bottom, spacing: 16) {
      VStack(alignment: .leading, spacing: 4) {
        Text(verbatim: pile.height)
          .font(.system(.title, design: .serif).weight(.semibold))
          .foregroundColor(.ink)
          .lineLimit(1)
          .minimumScaleFactor(0.6)
        Text(verbatim: pile.books)
          .font(.subheadline)
          .foregroundColor(.inkSecondary)
          .lineLimit(2)
          .minimumScaleFactor(0.8)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .padding(.vertical, 16)
      if let picture {
        Image(uiImage: picture)
          .resizable()
          .fullColorIfAvailable()
          .aspectRatio(contentMode: .fit)
          .accessibilityHidden(true)
      }
    }
    .padding(EdgeInsets(top: 12, leading: 20, bottom: 0, trailing: 20))
    .widgetBackground(Color.canvas)
  }
}

struct MessageView: View {
  let symbol: String
  let text: Text

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Image(systemName: symbol)
        .font(.title3)
        .foregroundColor(.inkSecondary)
        .accessibilityHidden(true)
      Spacer(minLength: 0)
      text
        .font(.system(.headline, design: .serif))
        .foregroundColor(.ink)
        .minimumScaleFactor(0.7)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(16)
    .widgetBackground(Color.canvas)
  }
}

extension Color {
  static let canvas = dynamic(light: 0xFFFB_F8F3, dark: 0xFF0F_0E0C)
  static let ink = dynamic(light: 0xFF1C_1A17, dark: 0xFFFB_F8F3)
  static let inkSecondary = dynamic(light: 0xFF6E_675D, dark: 0xFFA3_9B8F)

  init(argb: UInt32) {
    self.init(UIColor(argb: argb))
  }

  private static func dynamic(light: UInt32, dark: UInt32) -> Color {
    Color(UIColor { UIColor(argb: $0.userInterfaceStyle == .dark ? dark : light) })
  }
}

extension UIColor {
  convenience init(argb: UInt32) {
    self.init(
      red: CGFloat(argb >> 16 & 0xFF) / 255,
      green: CGFloat(argb >> 8 & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: CGFloat(argb >> 24 & 0xFF) / 255)
  }
}

extension EnvironmentValues {
  var keepsBackground: Bool {
    if #available(iOS 17.0, *) { return showsWidgetContainerBackground }
    return true
  }
}

extension View {
  @ViewBuilder
  func widgetBackground<Background: View>(_ background: Background) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { background }
    } else {
      self.background(background)
    }
  }
}

extension Image {
  @ViewBuilder
  func fullColorIfAvailable() -> some View {
    if #available(iOS 18.0, *) {
      widgetAccentedRenderingMode(.fullColor)
    } else {
      self
    }
  }
}

extension WidgetConfiguration {
  func contentMarginsDisabledIfAvailable() -> some WidgetConfiguration {
    if #available(iOS 17.0, *) { return contentMarginsDisabled() }
    return self
  }
}
