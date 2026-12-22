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
  // iOS lists every widget in the bundle, whatever the app's own flags say. The khatma's is left out
  // of release builds until `khatma` is on in FeatureFlags.store(); then add KHATMA_WIDGET to the
  // Release configuration of this target.
  @main
  struct SakinaWidgetBundle: WidgetBundle {
    var body: some Widget {
      PrayerWidget()
    }
  }
#endif
