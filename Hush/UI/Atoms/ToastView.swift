import SwiftUI

/// Auto-dismissing notification bar that appears at the top of the screen.
struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(HushTypography.caption)
            .foregroundStyle(.white)
            .padding(.horizontal, HushSpacing.md)
            .padding(.vertical, HushSpacing.sm)
            .background(HushColors.toastBackground.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

/// Modifier that shows a toast with automatic dismissal.
struct ToastModifier: ViewModifier {
    @Binding var isPresented: Bool
    let message: String
    var duration: TimeInterval = 3

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if isPresented {
                ToastView(message: message)
                    .padding(.top, HushSpacing.md)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                            withAnimation(.easeOut(duration: 0.3)) {
                                isPresented = false
                            }
                        }
                    }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isPresented)
    }
}

extension View {
    /// Shows an auto-dismissing toast at the top of the view.
    func toast(isPresented: Binding<Bool>, message: String, duration: TimeInterval = 3) -> some View {
        modifier(ToastModifier(isPresented: isPresented, message: message, duration: duration))
    }
}

#Preview {
    ToastView(message: "App blocking is off. Enable in Settings.")
        .padding()
}
