import SwiftUI
import Combine
import AVFoundation

struct FloatingHomeButton: View {
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 0) {
            // Nav bar — sits just below status bar automatically
            navBar
            Spacer()
        }
        .transition(.move(edge: .top).combined(with: .opacity))
        .allowsHitTesting(true)
    }

    private var navBar: some View {
        HStack(spacing: 0) {
            // Home button
            Button {
                pressed = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    pressed = false
                    action()
                }
            } label: {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue.opacity(0.4), Color.purple.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 32, height: 32)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            )
                        Image(systemName: "house.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    Text("Home")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
                .scaleEffect(pressed ? 0.92 : 1.0)
                .animation(.spring(response: 0.2, dampingFraction: 0.5), value: pressed)
            }
            .padding(.leading, 16)

            Spacer()

            // Center title
            Text("Tic Tac Toe")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [.blue, .purple],
                                   startPoint: .leading, endPoint: .trailing)
                )

            Spacer()

            // Invisible balance item
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.clear)
                    .frame(width: 32, height: 32)
                Text("Home")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.clear)
            }
            .padding(.trailing, 16)
        }
        .frame(height: 52)
        .background(
            ZStack {
                Color(hex: "1a1a2e").opacity(0.92)
                LinearGradient(
                    colors: [Color.blue.opacity(0.12), Color.purple.opacity(0.08)],
                    startPoint: .leading, endPoint: .trailing
                )
            }
            .background(.ultraThinMaterial)
            .environment(\.colorScheme, .dark)
        )
        .overlay(
            // bottom divider line
            VStack {
                Spacer()
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.blue.opacity(0.5), Color.purple.opacity(0.5)],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
            }
        )
    }
}

