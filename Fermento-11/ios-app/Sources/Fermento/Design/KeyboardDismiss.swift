import SwiftUI
import UIKit

enum KeyboardDismiss {
    static func resign() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct KitchenKeyboardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Gotowe") {
                        KeyboardDismiss.resign()
                    }
                    .font(.headline)
                }
            }
            .simultaneousGesture(
                TapGesture().onEnded {
                    KeyboardDismiss.resign()
                }
            )
    }
}

extension View {
    func kitchenKeyboard() -> some View {
        modifier(KitchenKeyboardModifier())
    }

    func dismissesKeyboardInteractively() -> some View {
        scrollDismissesKeyboard(.interactively)
    }
}
