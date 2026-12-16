//
//  TouchGamepad.swift
//  OmniRetro
//
//  The on-screen pad. Shaped per console: two buttons for NES and Game Boy,
//  four plus shoulders for GBA and SNES, two rows of three for Genesis.
//

import SwiftUI

/// A control the pad can emit, mapped to a keyboard key the core listens for.
enum PadControl: String, CaseIterable {
    case up, down, left, right
    case a, b, c, x, y, z
    case l, r
    case start, select

    /// The key EmulatorJS maps this control to by default.
    var key: String {
        switch self {
        case .up: "ArrowUp"
        case .down: "ArrowDown"
        case .left: "ArrowLeft"
        case .right: "ArrowRight"
        case .a: "x"
        case .b: "z"
        case .c: "c"
        case .x: "a"
        case .y: "s"
        case .z: "d"
        case .l: "q"
        case .r: "e"
        case .start: "Enter"
        case .select: "Shift"
        }
    }
}

struct TouchGamepad: View {
    let style: PadStyle
    let accent: Color
    let onPress: (PadControl, Bool) -> Void

    var body: some View {
        HStack(alignment: .bottom) {
            dpad
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 10) {
                if style.hasShoulders {
                    HStack(spacing: 12) {
                        shoulder("L", .l)
                        shoulder("R", .r)
                    }
                }
                menuRow
            }
            .frame(maxWidth: .infinity, alignment: .center)

            faceButtons
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }

    // MARK: - D-pad

    private var dpad: some View {
        let size: CGFloat = 44
        return ZStack {
            padButton(.up, symbol: "chevron.up", size: size)
                .offset(y: -size)
            padButton(.down, symbol: "chevron.down", size: size)
                .offset(y: size)
            padButton(.left, symbol: "chevron.left", size: size)
                .offset(x: -size)
            padButton(.right, symbol: "chevron.right", size: size)
                .offset(x: size)
        }
        .frame(width: size * 3, height: size * 3)
    }

    private func padButton(_ control: PadControl, symbol: String, size: CGFloat) -> some View {
        HoldButton(onPress: { down in onPress(control, down) }) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                )
                .overlay(
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(RetroTheme.textSecondary)
                )
                .frame(width: size, height: size)
        }
    }

    // MARK: - Face buttons

    private var faceButtons: some View {
        Group {
            switch style {
            case .simple:
                HStack(spacing: 14) {
                    faceButton(.b, label: "B")
                    faceButton(.a, label: "A")
                }
            case .standard, .fourFace:
                VStack(spacing: 8) {
                    HStack(spacing: 14) {
                        faceButton(.y, label: "Y")
                        faceButton(.x, label: "X")
                    }
                    HStack(spacing: 14) {
                        faceButton(.b, label: "B")
                        faceButton(.a, label: "A")
                    }
                }
            case .sixButton:
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        faceButton(.x, label: "X", small: true)
                        faceButton(.y, label: "Y", small: true)
                        faceButton(.z, label: "Z", small: true)
                    }
                    HStack(spacing: 12) {
                        faceButton(.a, label: "A", small: true)
                        faceButton(.b, label: "B", small: true)
                        faceButton(.c, label: "C", small: true)
                    }
                }
            }
        }
    }

    private func faceButton(_ control: PadControl, label: String, small: Bool = false) -> some View {
        let size: CGFloat = small ? 46 : 56
        return HoldButton(onPress: { down in onPress(control, down) }) {
            Circle()
                .fill(accent.opacity(0.16))
                .overlay(Circle().strokeBorder(accent.opacity(0.45), lineWidth: 1))
                .overlay(
                    Text(label)
                        .font(.system(size: small ? 16 : 19, weight: .bold, design: .rounded))
                        .foregroundStyle(accent)
                )
                .frame(width: size, height: size)
        }
    }

    // MARK: - Shoulders and menu

    private func shoulder(_ label: String, _ control: PadControl) -> some View {
        HoldButton(onPress: { down in onPress(control, down) }) {
            Capsule()
                .fill(Color.white.opacity(0.10))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                .overlay(
                    Text(label)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(RetroTheme.textSecondary)
                )
                .frame(width: 62, height: 30)
        }
    }

    private var menuRow: some View {
        HStack(spacing: 10) {
            HoldButton(onPress: { down in onPress(.select, down) }) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        Text("SELECT")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(RetroTheme.textTertiary)
                    )
                    .frame(width: 56, height: 24)
            }
            HoldButton(onPress: { down in onPress(.start, down) }) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        Text("START")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(RetroTheme.textTertiary)
                    )
                    .frame(width: 56, height: 24)
            }
        }
    }
}

/// A button that reports both edges of a press, so the emulated key can be held.
struct HoldButton<Content: View>: View {
    let onPress: (Bool) -> Void
    @ViewBuilder let content: Content
    @State private var isPressed = false

    var body: some View {
        content
            .scaleEffect(isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: isPressed)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !isPressed else { return }
                        isPressed = true
                        onPress(true)
                    }
                    .onEnded { _ in
                        isPressed = false
                        onPress(false)
                    }
            )
    }
}