import WidgetKit
import SwiftUI

@main
struct FermentoWidgetBundle: WidgetBundle {
    var body: some Widget {
        FermentationWidget()
        BatchLiveActivityWidget()
    }
}
