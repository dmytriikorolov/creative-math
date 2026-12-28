import SwiftUI

enum Design {
    static let canvas = Color(red: 12/255, green: 13/255, blue: 14/255)
    static let surface = Color(red: 18/255, green: 19/255, blue: 20/255)
    static let toolbar = Color(red: 24/255, green: 25/255, blue: 27/255)
    static let elevated = Color(red: 27/255, green: 29/255, blue: 31/255)
    static let hover = Color(red: 35/255, green: 37/255, blue: 39/255)
    static let selected = Color(red: 44/255, green: 47/255, blue: 49/255)
    static let border = Color(red: 41/255, green: 43/255, blue: 45/255)
    static let rule = Color(red: 60/255, green: 62/255, blue: 64/255)
    static let primary = Color(red: 232/255, green: 232/255, blue: 230/255)
    static let secondary = Color(red: 160/255, green: 163/255, blue: 165/255)
    static let line = Color(red: 196/255, green: 203/255, blue: 205/255)
    static let accent = Color(red: 174/255, green: 188/255, blue: 194/255)
    static let trajectory = Color(red: 166/255, green: 216/255, blue: 205/255)
    static let error = Color(red: 239/255, green: 142/255, blue: 142/255)
    static let instrument = Color(red: 32/255, green: 34/255, blue: 36/255)
    static let readout = Font.system(size: 13, weight: .medium).monospacedDigit()
    static let title = Font.system(size: 32, design: .serif)
    static let equation = Font.system(size: 19, design: .serif)
    static let section = Font.system(size: 14, weight: .semibold)
    static let body = Font.system(size: 13)
    static let metadata = Font.system(size: 11)
    static let numeric = Font.system(size: 12, design: .monospaced)
}

struct StudioPlayStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 36, height: 36)
            .foregroundStyle(Design.canvas)
            .background(hovered ? Color.white : Design.primary, in: Circle())
            .opacity(!enabled ? 0.4 : configuration.isPressed ? 0.65 : 1)
            .contentShape(Circle())
            .onHover { hovered = $0 }
    }
}
