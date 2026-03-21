//
//  PixelArtTheme.swift
//  garden
//
//  Reusable pixel-art styled UI components using Sprout Lands UI Pack colors.
//

import SwiftUI

// MARK: - Sprout Lands Color Palette

enum SLColor {
    /// Warm tan fill – main panel body
    static let fill    = Color(red: 232/255, green: 207/255, blue: 166/255)
    /// Light cream highlight – inner glow
    static let light   = Color(red: 243/255, green: 229/255, blue: 194/255)
    /// Medium brown – border accent
    static let medium  = Color(red: 196/255, green: 154/255, blue: 108/255)
    /// Dark brown – border outline
    static let dark    = Color(red: 170/255, green: 121/255, blue: 89/255)
    /// Shadow – deepest outline / drop shadow
    static let shadow  = Color(red: 144/255, green: 98/255, blue: 93/255)
    /// Forest green – background (replaces old water teal)
    static let water   = Color(red: 30/255, green: 65/255, blue: 14/255)
    /// Dark text on panels
    static let text    = Color(red: 100/255, green: 70/255, blue: 55/255)
    /// Lighter text
    static let textLight = Color(red: 140/255, green: 105/255, blue: 80/255)
}

// MARK: - Pixel Art Panel Background

/// A warm wooden panel background inspired by Sprout Lands dialog boxes.
struct PixelPanel<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(SLColor.fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(SLColor.dark, lineWidth: 3)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(SLColor.light, lineWidth: 1.5)
                            .padding(3)
                    )
                    .shadow(color: SLColor.shadow.opacity(0.4), radius: 0, x: 0, y: 3)
            )
    }
}

// MARK: - Pixel Art Button

/// A pixel art styled button using a sprite button background with an icon overlay.
struct PixelButton: View {
    let iconName: String       // asset catalog name for the 16×16 icon
    let label: String
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    // Button background sprite
                    Image(isPressed ? "ui_btn_green_pressed" : "ui_btn_green")
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 52, height: 56)

                    // Icon overlay
                    Image(iconName)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 28, height: 28)
                        .offset(y: isPressed ? 1 : -1)
                }
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(SLColor.text)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelPressStyle(isPressed: $isPressed))
    }
}

/// Custom button style that tracks press state.
struct PixelPressStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                isPressed = newValue
            }
    }
}

// MARK: - Pixel Art Top Bar

struct PixelTopBar: View {
    let gardenName: String
    let isPaired: Bool
    let onSettings: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(gardenName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(SLColor.text)

                HStack(spacing: 4) {
                    Circle()
                        .fill(isPaired ? Color.green : Color.orange)
                        .frame(width: 7, height: 7)
                    Text(isPaired ? "Partner connected" : "Solo")
                        .font(.system(size: 11))
                        .foregroundStyle(SLColor.textLight)
                }
            }

            Spacer()

            Button(action: onSettings) {
                Image("ui_wicon_1_1")
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 28, height: 28)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Sheet Header

/// Pixel-art styled header for bottom sheets.
struct PixelSheetHeader: View {
    let title: String
    let dismiss: DismissAction

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(SLColor.text)
            Spacer()
            Button {
                dismiss()
            } label: {
                Image("ui_wicon_4_2")
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 24, height: 24)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }
}

// MARK: - View Modifier for Pixel Panel Background on Sheets

struct PixelSheetBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(SLColor.fill.ignoresSafeArea())
    }
}

extension View {
    func pixelSheetBackground() -> some View {
        modifier(PixelSheetBackground())
    }
}
