#if WIDGET_EXTENSION && canImport(WidgetKit) && (os(iOS) || os(macOS))
import SwiftUI
import WidgetKit

@main
struct PolymathWidgetBundle: WidgetBundle {
    var body: some Widget {
        PolymathSummaryWidget()
        PolymathMomentumWidget()
        PolymathHabitsWidget()
        PolymathActiveFocusWidget()
        #if os(iOS)
        if #available(iOS 16.2, *) {
            PolymathFocusLiveActivityWidget()
        }
        #endif
    }
}
#endif
