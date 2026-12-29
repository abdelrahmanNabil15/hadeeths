import CoreText
import SwiftUI
import UIKit
import WidgetKit

extension Color {
  init(_ rgb: RGB) {
    self.init(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
  }

  init(hex: UInt32) {
    self.init(RGB(hex))
  }
}

enum Palette {
  static let flame = Color(hex: 0xFFC95F)
  static let gold = Color(hex: 0xD9A648)
  static let cream = RGB(0xF7ECD3)
  static let moon = Color(hex: 0xFFF3D0)
  static let warm = Color(hex: 0xFFE9B8)

  /// Khayameya cloth: madder, leaf, indigo (ClothColors in the app).
  static let cloth = [RGB(0xA5352A), RGB(0x2F7257), RGB(0x23405F)]
  static let flags = [
    Color(cloth[0]), gold, Color(cloth[1]), Color(cream), Color(cloth[2]),
  ]
}

enum WidgetFont {
  /// Cairo is a variable font: the weight is set on its axis.
  static func cairo(_ size: CGFloat, _ weight: Int) -> Font {
    guard let base = UIFont(name: "Cairo-Regular", size: size) else {
      return .system(size: size, weight: .semibold)
    }
    let axis = 0x7767_6874  // "wght"
    let descriptor = base.fontDescriptor.addingAttributes([
      UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [axis: weight]
    ])
    return Font(UIFont(descriptor: descriptor, size: size) as CTFont)
  }

  static func amiri(_ size: CGFloat) -> Font {
    .custom("Amiri-Bold", fixedSize: size)
  }
}

/// `text` in its own direction: "المغرب 5:35 م" reads right to left on an English phone too.
func inOwnDirection(_ text: String) -> String {
  "\u{2068}\(text)\u{2069}"
}

extension View {
  /// The widget's background, as each iOS version wants it.
  @ViewBuilder
  func widgetBackground<Background: View>(_ background: Background) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { background }
    } else {
      ZStack {
        background
        self
      }
    }
  }
}
