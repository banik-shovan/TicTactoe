import SwiftUI

// MARK: - All Stats View (sheet from Welcome)

struct AllStatsView: View {
    @EnvironmentObject var store: ProfileStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    var sorted: [PlayerProfile] {
        store.profiles.sorted { $0.wins > $1.wins }
    }

    var body: some View {
        ZStack {
            Color(hex: "EFEFEB").ignoresSafeArea()

            VStack(spacing: 0) {
                // Header bar
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("LEADERBOARD")
                            .font(.system(size: 10, weight: .black))
                            .tracking(3)
                            .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
                        Text("Player Stats")
                            .font(.system(size: 26, weight: .black))
                            .foregroundColor(Color(hex: "1a1a1a"))
                    }
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(Color(hex: "1a1a1a").opacity(0.5))
                            .frame(width: 34, height: 34)
                            .background(Color(hex: "1a1a1a").opacity(0.08))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 28)
                .padding(.bottom, 20)

                if sorted.isEmpty {
                    Spacer()
                    Text("No players yet")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, profile in
                                Button {
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                        appState.screen = .stats(profile)
                                    }
                                } label: {
                                    LeaderboardRow(rank: idx + 1, profile: profile)
                                }
                                .buttonStyle(NBButtonStyle())
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .presentationDetents([.large])
    }
}

// MARK: - Leaderboard Row

struct LeaderboardRow: View {
    let rank: Int
    let profile: PlayerProfile

    private var medalEmoji: String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return ""
        }
    }

    private var rankColor: Color {
        switch rank {
        case 1: return Color(hex: "F1C40F")
        case 2: return Color(hex: "95A5A6")
        case 3: return Color(hex: "CD7F32")
        default: return Color(hex: "1a1a1a").opacity(0.3)
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Rank
            ZStack {
                if rank <= 3 {
                    Text(medalEmoji)
                        .font(.system(size: 28))
                } else {
                    Text("\(rank)")
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
                }
            }
            .frame(width: 34)

            // Avatar
            ZStack {
                Circle()
                    .fill(rank <= 3
                          ? rankColor.opacity(0.15)
                          : Color(hex: "1a1a1a").opacity(0.07))
                    .frame(width: 44, height: 44)
                Text(String(profile.name.prefix(1)).uppercased())
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(rank <= 3 ? rankColor : Color(hex: "1a1a1a").opacity(0.5))
            }

            // Name + chips
            VStack(alignment: .leading, spacing: 5) {
                Text(profile.name)
                    .font(.system(size: 15, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a"))
                HStack(spacing: 8) {
                    miniChip("W", value: profile.wins,   color: Color(hex: "27AE60"))
                    miniChip("L", value: profile.losses, color: Color(hex: "C0392B"))
                    miniChip("D", value: profile.draws,  color: Color(hex: "E67E22"))
                }
            }

            Spacer()

            // Win rate
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(profile.winRate)%")
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(rank <= 3 ? rankColor : Color(hex: "1a1a1a"))
                Text("win rate")
                    .font(.system(size: 9, weight: .black))
                    .tracking(1)
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.2))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(hex: "1a1a1a").opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(hex: "1a1a1a").opacity(0.08), lineWidth: 1)
        )
    }

    private func miniChip(_ label: String, value: Int, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.28))
            Text("\(value)")
                .font(.system(size: 11, weight: .black))
                .foregroundColor(color)
        }
    }
}

// MARK: - Individual Player Stats View

struct PlayerStatsView: View {
    let profile: PlayerProfile
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var store: ProfileStore

    @State private var showDeleteConfirm = false
    @State private var showRename = false
    @State private var editedName = ""
    @State private var appeared = false

    private var live: PlayerProfile {
        store.profiles.first(where: { $0.id == profile.id }) ?? profile
    }

    var body: some View {
        ZStack {
            Color(hex: "EFEFEB").ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    topBar
                    heroSection
                    ringSection
                    statsSection
                    Spacer(minLength: 48)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.4).delay(0.1)) { appeared = true }
        }
        .alert("Delete \(live.name)?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                store.delete(live)
                appState.screen = .welcome
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All stats will be permanently lost.")
        }
        .sheet(isPresented: $showRename) {
            RenameSheet(name: $editedName) {
                let t = editedName.trimmingCharacters(in: .whitespaces)
                if !t.isEmpty {
                    var updated = live
                    updated.name = t
                    store.update(updated)
                }
                showRename = false
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button {
                appState.screen = .welcome
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .black))
                    Text("Back")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.45))
            }
            Spacer()
            HStack(spacing: 8) {
                actionPill(icon: "pencil", label: "Rename",
                           fg: Color(hex: "1a1a1a"), bg: Color(hex: "1a1a1a").opacity(0.08)) {
                    editedName = live.name
                    showRename = true
                }
                actionPill(icon: "trash", label: "Delete",
                           fg: Color(hex: "C0392B"), bg: Color(hex: "C0392B").opacity(0.09)) {
                    showDeleteConfirm = true
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 8)
    }

    private func actionPill(icon: String, label: String,
                            fg: Color, bg: Color,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(label)
                    .font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(fg)
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(bg)
            .clipShape(Capsule())
        }
        .buttonStyle(NBButtonStyle())
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 10) {
            // Avatar
            ZStack {
                // Soft shadow ring
                Circle()
                    .fill(Color(hex: "1a1a1a").opacity(0.06))
                    .frame(width: 96, height: 96)
                    .blur(radius: 8)
                    .offset(y: 6)

                Circle()
                    .fill(Color(hex: "1a1a1a"))
                    .frame(width: 84, height: 84)

                Text(String(live.name.prefix(1)).uppercased())
                    .font(.system(size: 36, weight: .black))
                    .foregroundColor(Color(hex: "EFEFEB"))
            }
            .padding(.top, 16)

            // Name
            Text(live.name)
                .font(.system(size: 26, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a"))

            // Total games badge
            HStack(spacing: 5) {
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 11))
                Text("\(live.totalGames) games played")
                    .font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(Color(hex: "1a1a1a").opacity(0.38))
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color(hex: "1a1a1a").opacity(0.06))
            .clipShape(Capsule())
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .padding(.bottom, 28)
    }

    // MARK: - Win Rate Ring

    private var ringSection: some View {
        VStack(spacing: 20) {
            StatsWinRing(percent: live.winRate,
                         wins: live.wins,
                         losses: live.losses,
                         draws: live.draws)

            // W / L / D  summary row
            HStack(spacing: 0) {
                bigStatCol(value: live.wins,   label: "WINS",   color: Color(hex: "27AE60"))
                statDivider
                bigStatCol(value: live.losses, label: "LOSSES", color: Color(hex: "C0392B"))
                statDivider
                bigStatCol(value: live.draws,  label: "DRAWS",  color: Color(hex: "E67E22"))
            }
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(hex: "1a1a1a").opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color(hex: "1a1a1a").opacity(0.08), lineWidth: 1)
            )
            .padding(.horizontal, 24)
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 16)
        .animation(.easeOut(duration: 0.4).delay(0.15), value: appeared)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color(hex: "1a1a1a").opacity(0.08))
            .frame(width: 1, height: 40)
    }

    private func bigStatCol(value: Int, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 34, weight: .black))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 9, weight: .black))
                .tracking(1.5)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.32))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Breakdown Cards

    private var statsSection: some View {
        VStack(spacing: 12) {
            breakdownCard(
                icon: "👥",
                title: "VS HUMAN",
                w: live.winsVsHuman,
                l: live.lossesVsHuman,
                d: live.drawsVsHuman,
                note: nil
            )
            breakdownCard(
                icon: "🤖",
                title: "VS NORMAL AI",
                w: live.winsVsNormal,
                l: live.lossesVsNormal,
                d: live.drawsVsNormal,
                note: nil
            )
            breakdownCard(
                icon: "😈",
                title: "VS HARDEST AI",
                w: live.winsVsHard,
                l: live.lossesVsHard,
                d: live.drawsVsHard,
                note: hardNote
            )

            // Achievement badge
            achievementBadge
                .padding(.top, 4)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
        .animation(.easeOut(duration: 0.4).delay(0.25), value: appeared)
    }

    private func breakdownCard(icon: String, title: String,
                               w: Int, l: Int, d: Int,
                               note: String?) -> some View {
        VStack(spacing: 14) {
            // Header
            HStack {
                Text(icon)
                    .font(.system(size: 16))
                Text(title)
                    .font(.system(size: 11, weight: .black))
                    .tracking(2)
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.45))
                Spacer()
                let total = w + l + d
                Text("\(total) games")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.28))
            }

            // Bar chart (visual proportion)
            let total = w + l + d
            if total > 0 {
                GeometryReader { geo in
                    HStack(spacing: 3) {
                        if w > 0 {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "27AE60"))
                                .frame(width: geo.size.width * CGFloat(w) / CGFloat(total))
                        }
                        if l > 0 {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "C0392B"))
                                .frame(width: geo.size.width * CGFloat(l) / CGFloat(total))
                        }
                        if d > 0 {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "E67E22"))
                                .frame(width: geo.size.width * CGFloat(d) / CGFloat(total))
                        }
                    }
                }
                .frame(height: 8)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(hex: "1a1a1a").opacity(0.08))
                    .frame(height: 8)
            }

            // Numbers
            HStack(spacing: 0) {
                miniStatBox("W", value: w, color: Color(hex: "27AE60"))
                miniStatBox("L", value: l, color: Color(hex: "C0392B"))
                miniStatBox("D", value: d, color: Color(hex: "E67E22"))
                miniStatBox("TOTAL", value: w + l + d, color: Color(hex: "1a1a1a").opacity(0.5))
            }

            // Note
            if let note = note {
                Text(note)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: "1a1a1a").opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color(hex: "1a1a1a").opacity(0.08), lineWidth: 1)
        )
    }

    private func miniStatBox(_ label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 3) {
            Text("\(value)")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 8, weight: .black))
                .tracking(1)
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.28))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Computed helpers

    private var hardNote: String? {
        if live.winsVsHard > 0 {
            return "🏆 Beaten the unbeatable \(live.winsVsHard)×!"
        }
        if live.lossesVsHard > 0 || live.drawsVsHard > 0 {
            return "😵 The AI hasn't lost yet…"
        }
        return nil
    }

    // Returns EmptyView when totalGames == 0 (no padding impact)
    @ViewBuilder
    private var achievementBadge: some View {
        if live.totalGames > 0 {
            HStack(spacing: 10) {
                Text(badgeEmoji)
                    .font(.system(size: 22))
                Text(badgeText)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.6))
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hex: "1a1a1a").opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(hex: "1a1a1a").opacity(0.08), lineWidth: 1)
            )
        }
    }

    private var badgeEmoji: String {
        let wr = live.winRate
        let tg = live.totalGames
        if wr >= 80 { return "🔥" }
        if wr >= 60 { return "⚡" }
        if wr >= 40 { return "🎯" }
        if tg >= 10 { return "💪" }
        return "🌱"
    }

    private var badgeText: String {
        let wr = live.winRate
        let tg = live.totalGames
        if wr >= 80 { return "Unstoppable — \(wr)% win rate!" }
        if wr >= 60 { return "On a roll — \(wr)% win rate" }
        if wr >= 40 { return "Holding steady at \(wr)%" }
        if tg >= 10 { return "Experience is the best teacher" }
        return "Just getting started!"
    }
}

// MARK: - Win Rate Ring (redesigned)

struct StatsWinRing: View {
    let percent: Int
    let wins: Int
    let losses: Int
    let draws: Int

    @State private var animated = false

    private var ringColor: Color {
        if percent >= 60 { return Color(hex: "27AE60") }
        if percent >= 35 { return Color(hex: "E67E22") }
        return Color(hex: "C0392B")
    }

    var body: some View {
        ZStack {
            // Background track
            Circle()
                .stroke(Color(hex: "1a1a1a").opacity(0.07), lineWidth: 14)
                .frame(width: 148, height: 148)

            // Progress arc
            Circle()
                .trim(from: 0, to: animated ? CGFloat(percent) / 100 : 0)
                .stroke(
                    ringColor,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .frame(width: 148, height: 148)
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 1.1), value: animated)

            // Shadow glow behind arc
            Circle()
                .trim(from: 0, to: animated ? CGFloat(percent) / 100 : 0)
                .stroke(
                    ringColor.opacity(0.18),
                    style: StrokeStyle(lineWidth: 22, lineCap: .round)
                )
                .frame(width: 148, height: 148)
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 1.1), value: animated)
                .blur(radius: 6)

            // Center label
            VStack(spacing: 2) {
                Text("\(percent)")
                    .font(.system(size: 38, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a"))
                Text("%")
                    .font(.system(size: 12, weight: .black))
                    .tracking(1)
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
                    .offset(y: -4)
                Text("WIN RATE")
                    .font(.system(size: 8, weight: .black))
                    .tracking(2)
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
            }
        }
        .onAppear { animated = true }
    }
}
