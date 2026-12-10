import SwiftUI

// MARK: - Custom Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .blue
    var isDisabled: Bool = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isDisabled ? color.opacity(0.5) : color)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var color: Color = .blue
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(color, lineWidth: 2)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(configuration.isPressed ? Color.red.opacity(0.8) : Color.red)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// Not: SwiftUI'nin kendi PlainButtonStyle'ı ile çakışmaması için adı değiştirildi.
struct ScalePlainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct IconButtonStyle: ButtonStyle {
    var color: Color = .blue
    var size: CGFloat = 44
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2)
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(color.opacity(configuration.isPressed ? 0.3 : 0.1))
            )
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Button Style Extensions
extension ButtonStyle where Self == PrimaryButtonStyle {
    static func primary(color: Color = .blue, isDisabled: Bool = false) -> PrimaryButtonStyle {
        PrimaryButtonStyle(color: color, isDisabled: isDisabled)
    }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static func secondary(color: Color = .blue) -> SecondaryButtonStyle {
        SecondaryButtonStyle(color: color)
    }
}

extension ButtonStyle where Self == DestructiveButtonStyle {
    static var destructive: DestructiveButtonStyle {
        DestructiveButtonStyle()
    }
}

extension ButtonStyle where Self == ScalePlainButtonStyle {
    static var scalePlain: ScalePlainButtonStyle {
        ScalePlainButtonStyle()
    }
}

extension ButtonStyle where Self == IconButtonStyle {
    static func icon(color: Color = .blue, size: CGFloat = 44) -> IconButtonStyle {
        IconButtonStyle(color: color, size: size)
    }
}

// MARK: - Animated Button Modifier
struct AnimatedButton: ViewModifier {
    @State private var isPressed = false
    let animation: Animation
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .animation(animation, value: isPressed)
            .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
                isPressed = pressing
            }, perform: {})
    }
}

extension View {
    func animatedButton(animation: Animation = .easeInOut(duration: 0.1)) -> some View {
        modifier(AnimatedButton(animation: animation))
    }
}

// MARK: - Pressable Button Style
struct PressableButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    var animation: Animation = .easeInOut(duration: 0.1)
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .animation(animation, value: configuration.isPressed)
    }
}

// MARK: - Long Press Button Style
struct LongPressButtonStyle: ButtonStyle {
    var minimumDuration: Double = 0.5
    var action: (() -> Void)?
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
            .onLongPressGesture(minimumDuration: minimumDuration) {
                action?()
            }
    }
}

// MARK: - Haptic Feedback Button Style
struct HapticButtonStyle: ButtonStyle {
    let style: UIImpactFeedbackGenerator.FeedbackStyle
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    let generator = UIImpactFeedbackGenerator(style: style)
                    generator.prepare()
                    generator.impactOccurred()
                }
            }
    }
}

extension ButtonStyle where Self == HapticButtonStyle {
    static func haptic(style: UIImpactFeedbackGenerator.FeedbackStyle = .light) -> HapticButtonStyle {
        HapticButtonStyle(style: style)
    }
}