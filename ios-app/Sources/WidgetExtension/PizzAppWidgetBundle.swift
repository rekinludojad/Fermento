import WidgetKit
import SwiftUI

@main
struct PizzAppWidgetBundle: WidgetBundle {
    var body: some Widget {
        FermentationWidget()
        BatchLiveActivityWidget()
    }
}
