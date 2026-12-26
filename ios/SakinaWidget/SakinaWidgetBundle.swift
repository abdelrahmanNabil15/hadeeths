import SwiftUI
import WidgetKit

#if KHATMA_WIDGET
  @main
  struct SakinaWidgetBundle: WidgetBundle {
    var body: some Widget {
      PrayerWidget()
      KhatmaWidget()
    }
  }
#else
  // iOS lists every widget in the bundle, whatever the app's own flags say. Without
  // `khatma` in FeatureFlags.store(), KHATMA_WIDGET must not be in the Release configuration of this
  // target, so that the khatma's is left out.
  @main
  struct SakinaWidgetBundle: WidgetBundle {
    var body: some Widget {
      PrayerWidget()
    }
  }
#endif
