//
//  DesignSystem.swift
//  SmarTrack — Perezoso Edition
//
//  Palette derived from the sloth: charcoal shirt, khaki cargos,
//  silver chain, warm brown fur, cream face.
//  Dark but with character — pastel accents, never flat.
//

import SwiftUI

// MARK: - Color Palette

extension Color {

    // ── Backgrounds ────────────────────────────────────────────────
    static let bgBase    = Color(hex: "0D0D12")   // near-black, slight purple tint
    static let bgSurface = Color(hex: "131320")   // sidebar, panels
    static let bgCard    = Color(hex: "1A1A28")   // cards
    static let bgCardAlt = Color(hex: "202032")   // hover / elevated cards

    // ── Borders ───────────────────────────────────────────────────
    static let borderSubtle = Color(hex: "1E1E30")
    static let borderNormal = Color(hex: "28283E")
    static let borderBold   = Color(hex: "363655")

    // ── Text ──────────────────────────────────────────────────────
    static let txtPrimary   = Color(hex: "EDE8E0")  // warm cream (fur belly)
    static let txtSecondary = Color(hex: "8A8098")  // muted mauve-grey
    static let txtTertiary  = Color(hex: "504860")  // very dim

    // ── Brand Accents (pastel-dark) ───────────────────────────────
    static let sage   = Color(hex: "7DAF96")  // soft green — primary action
    static let mauve  = Color(hex: "B090A0")  // dusty rose — warmth
    static let khaki  = Color(hex: "B8A882")  // from the pants — earthy
    static let steel  = Color(hex: "8898B0")  // from the chain — cool
    static let amber  = Color(hex: "C49060")  // from fur — warm highlight

    // ── Priority ──────────────────────────────────────────────────
    static let prioLow    = Color(hex: "6A9E88")
    static let prioMed    = Color(hex: "B0986A")
    static let prioHigh   = Color(hex: "C07A62")
    static let prioUrgent = Color(hex: "C06070")

    // ── Category ──────────────────────────────────────────────────
    static let catPersonal  = Color(hex: "B090A0")  // mauve
    static let catWork      = Color(hex: "8898B0")  // steel
    static let catHealth    = Color(hex: "7DAF96")  // sage
    static let catLearning  = Color(hex: "B8A882")  // khaki
    static let catFinance   = Color(hex: "8AACB0")  // teal
    static let catExam      = Color(hex: "C06070")  // dusty red
    static let catChallenge = Color(hex: "C49060")  // amber
    static let catOther     = Color(hex: "6A6880")  // dim

    // ── Hex init ──────────────────────────────────────────────────
    init(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.hasPrefix("#") { h = String(h.dropFirst()) }
        var val: UInt64 = 0
        Scanner(string: h).scanHexInt64(&val)
        self.init(
            red:   Double((val >> 16) & 0xFF) / 255,
            green: Double((val >>  8) & 0xFF) / 255,
            blue:  Double( val        & 0xFF) / 255
        )
    }
}

// MARK: - Category → color

extension TaskCategory {
    var accentColor: Color {
        switch self {
        case .personal:  return .catPersonal
        case .work:      return .catWork
        case .health:    return .catHealth
        case .learning:  return .catLearning
        case .finance:   return .catFinance
        case .exam:      return .catExam
        case .challenge: return .catChallenge
        case .other:     return .catOther
        }
    }
}

extension TaskPriority {
    var accentColor: Color {
        switch self {
        case .low:    return .prioLow
        case .medium: return .prioMed
        case .high:   return .prioHigh
        case .urgent: return .prioUrgent
        }
    }
}

// MARK: - Card

struct STCard<Content: View>: View {
    var padding: CGFloat = 14
    var accent: Color    = .clear
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(Color.bgCard)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        accent == .clear ? Color.borderNormal : accent.opacity(0.35),
                        lineWidth: 1
                    )
            )
    }
}

// MARK: - Section Header

struct STSectionHeader: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionLabel: String   = "Ver todo"

    var body: some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.txtTertiary)
                .tracking(1.5)
            Spacer()
            if let action {
                Button(actionLabel, action: action)
                    .font(.caption)
                    .foregroundStyle(Color.sage)
                    .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Pill Badge

struct PillBadge: View {
    let label: String
    let color: Color
    var compact: Bool = false

    var body: some View {
        Text(label)
            .font(compact ? .system(size: 9, weight: .semibold) : .system(size: 10, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, compact ? 2 : 3)
            .background(color.opacity(0.14), in: Capsule())
    }
}

// MARK: - Empty State

struct STEmptyState: View {
    let symbol: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 36, weight: .thin))
                .foregroundStyle(Color.txtTertiary)
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.txtSecondary)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Color.txtTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
}

// MARK: - Animated Sloth Mascot

struct MascotView: View {
    let allDone: Bool
    var size: CGFloat = 160

    @State private var breathe = false
    @State private var float   = false

    var body: some View {
        ZStack {
            // Standing — tasks pending
            Image("perezoso1")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .opacity(allDone ? 0 : 1)
                .scaleEffect(breathe ? 1.025 : 0.975)
                .offset(y: float ? -4 : 4)

            // Lying — all done
            Image("perezoso2")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size * 0.75)
                .opacity(allDone ? 1 : 0)
                .scaleEffect(breathe ? 1.015 : 0.985)
                .offset(y: float ? 2 : -2)
        }
        .animation(.spring(response: 0.7, dampingFraction: 0.6), value: allDone)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                breathe = true
            }
            withAnimation(.easeInOut(duration: 3.5).repeatForever(autoreverses: true)) {
                float = true
            }
        }
    }
}
