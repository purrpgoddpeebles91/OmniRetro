//
//  RetroTheme.swift
//  OmniRetro
//

import SwiftUI

enum RetroTheme {
    static let background = Color(hex: "#0A0B0E")
    static let surface = Color(hex: "#12141A")
    static let surfaceRaised = Color(hex: "#1A1D26")
    static let hairline = Color.white.opacity(0.08)
    static let textPrimary = Color(white: 0.96)
    static let textSecondary = Color(white: 0.60)
    static let textTertiary = Color(white: 0.38)
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        self.init(
            .sRGB,
            red: Double((value & 0xFF0000) >> 16) / 255,
            green: Double((value & 0x00FF00) >> 8) / 255,
            blue: Double(value & 0x0000FF) / 255,
            opacity: 1
        )
    }
}

/// A square tile showing a system's short mark, tinted flat with its accent colour.
struct SystemBadge: View {
    let system: RetroSystem
    var size: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(Color(hex: system.accentHex).opacity(0.18))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .strokeBorder(Color(hex: system.accentHex).opacity(0.35), lineWidth: 1)
            )
            .overlay(
                Text(system.mark)
                    .font(.system(size: size * 0.34, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: system.accentHex))
            )
            .frame(width: size, height: size)
    }
}