import SwiftUI

// MARK: - Comparable clamping

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let r, g, b: UInt64
        switch h.count {
        case 6: (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default: (r, g, b) = (0, 0, 0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255)
    }
}

// MARK: - Placeholder Extension

extension View {
    func placeholder<Content: View>(when show: Bool,
                                    @ViewBuilder placeholder: () -> Content) -> some View {
        ZStack(alignment: .leading) {
            if show { placeholder() }
            self
        }
    }
}

// MARK: - TTTButton

struct TTTButton: View {
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

// MARK: - RenameSheet

struct RenameSheet: View {
    @Binding var name: String
    let onSave: () -> Void

    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: "1a1a2e").ignoresSafeArea()
                VStack(spacing: 24) {
                    Text("Rename Player")
                        .font(.title2.weight(.bold))
                        .foregroundColor(.white)

                    TextField("", text: $name)
                        .placeholder(when: name.isEmpty) {
                            Text("Enter new name").foregroundColor(.white.opacity(0.3))
                        }
                        .font(.title3.weight(.medium))
                        .foregroundColor(.white)
                        .padding(14)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1))
                        .padding(.horizontal, 24)

                    TTTButton(title: "Save ✓", color: .blue) { onSave() }
                        .padding(.horizontal, 24)

                    Spacer()
                }
                .padding(.top, 32)
            }
            .navigationBarHidden(true)
        }
    }
}
