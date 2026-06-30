import SwiftUI

// MARK: - Player Setup View

struct PlayerSetupView: View {
    let playerNumber: Int

    @EnvironmentObject var store: ProfileStore
    @EnvironmentObject var appState: AppState

    @State private var showNew = false
    @State private var newName = ""
    @State private var selectedExisting: PlayerProfile? = nil
    @State private var showNameError = false
    @State private var fieldFocused = false

    private var isComputer: Bool { playerNumber == 2 && appState.isVsComputer }

    private var filteredProfiles: [PlayerProfile] {
        guard playerNumber == 2, let p1 = appState.player1 else { return store.profiles }
        return store.profiles.filter { $0.id != p1.id }
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            if isComputer {
                computerSetup
            } else {
                humanSetup
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear { showNew = filteredProfiles.isEmpty }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                appState.back()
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
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 8)
    }

    // MARK: - Step Indicator (P1 / P2)

    private var stepIndicator: some View {
        HStack(spacing: 0) {
            GlowStepPill(
                number: "1",
                label: "PLAYER 1",
                isActive: playerNumber == 1,
                isDone: playerNumber > 1
            )

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: "1a1a1a").opacity(playerNumber > 1 ? 0.45 : 0.18),
                            Color(hex: "1a1a1a").opacity(playerNumber == 2 ? 0.35 : 0.10)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 28, height: 2)
                .clipShape(Capsule())

            GlowStepPill(
                number: appState.isVsComputer ? "🤖" : "2",
                label: appState.isVsComputer ? "COMPUTER" : "PLAYER 2",
                isActive: playerNumber == 2,
                isDone: false
            )
        }
    }

    // MARK: - Computer Setup

    private var computerSetup: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            appState.isHardMode
                                ? Color(hex: "C0392B").opacity(0.18)
                                : Color(hex: "1a1a1a").opacity(0.10)
                        )
                        .frame(width: 100, height: 100)
                        .blur(radius: 18)

                    Text(appState.isHardMode ? "😈" : "🤖")
                        .font(.system(size: 64))
                }

                Text(appState.isHardMode ? "HARDEST" : "NORMAL AI")
                    .font(.system(size: 10, weight: .black))
                    .tracking(3)
                    .foregroundColor(appState.isHardMode ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a").opacity(0.4))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(appState.isHardMode ? Color(hex: "C0392B") : Color(hex: "1a1a1a").opacity(0.08))
                    .clipShape(Capsule())
                    .shadow(
                        color: appState.isHardMode ? Color(hex: "C0392B").opacity(0.35) : .clear,
                        radius: 10, x: 0, y: 4
                    )

                Text("Your Opponent")
                    .font(.system(size: 30, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a"))

                Text(appState.isHardMode
                    ? "Minimax AI — virtually unbeatable"
                    : "Smart AI with a few blind spots")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.4))
                    .multilineTextAlignment(.center)
            }

            Spacer()

            continueButton(
                isEnabled: true,
                isHard: appState.isHardMode
            ) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                appState.player2 = appState.computerProfile
                appState.screen = .chooseXO
            }
            .padding(.bottom, 48)
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Human Setup

    private var humanSetup: some View {
        VStack(spacing: 0) {
            stepIndicator
                .padding(.top, 12)
                .padding(.bottom, 22)

            VStack(spacing: 8) {
                Text("PLAYER \(playerNumber)")
                    .font(.system(size: 10, weight: .black))
                    .tracking(3)
                    .foregroundColor(Color(hex: "EFEFEB"))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color(hex: "1a1a1a").opacity(0.78))
                    .clipShape(Capsule())
                    .shadow(color: Color(hex: "1a1a1a").opacity(0.22), radius: 8, x: 0, y: 3)

                Text(playerNumber == 1 ? "Who's playing?" : "Second player?")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(Color(hex: "1a1a1a"))
            }
            .padding(.bottom, 24)

            if !filteredProfiles.isEmpty {
                HStack(spacing: 8) {
                    setupTab(label: "New Player", isActive: showNew)  { showNew = true  }
                    setupTab(label: "Existing Player",   isActive: !showNew) { showNew = false }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }

            if showNew || filteredProfiles.isEmpty {
                newPlayerForm
            } else {
                existingPlayerList
            }
        }
    }

    private func setupTab(label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .black))
                .tracking(0.5)
                .foregroundColor(isActive ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a").opacity(0.45))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: isActive
                            ? [Color(hex: "2d2d2d"), Color(hex: "1a1a1a")]
                            : [Color(hex: "1a1a1a").opacity(0.07), Color(hex: "1a1a1a").opacity(0.07)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(
                    color: isActive ? Color(hex: "1a1a1a").opacity(0.22) : .clear,
                    radius: 8, x: 0, y: 3
                )
        }
        .buttonStyle(NBButtonStyle())
    }

    // MARK: - New Player Form

    private var newPlayerForm: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("YOUR NAME")
                    .font(.system(size: 10, weight: .black))
                    .tracking(3)
                    .foregroundColor(Color(hex: "1a1a1a").opacity(0.35))
                    .padding(.horizontal, 4)

                TextField("", text: $newName)
                    .placeholder(when: newName.isEmpty) {
                        Text("e.g. Shova")
                            .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
                    }
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color(hex: "1a1a1a"))
                    .padding(16)
                    .background(Color(hex: "1a1a1a").opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(
                                showNameError
                                    ? Color(hex: "C0392B")
                                    : Color(hex: "1a1a1a").opacity(0.15),
                                lineWidth: 1.5
                            )
                    )
                    .shadow(
                        color: showNameError
                            ? Color(hex: "C0392B").opacity(0.18)
                            : Color(hex: "1a1a1a").opacity(0.06),
                        radius: 8, x: 0, y: 3
                    )

                if showNameError {
                    HStack(spacing: 5) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.system(size: 11))
                        Text("Please enter a name")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(Color(hex: "C0392B"))
                    .padding(.horizontal, 4)
                }
            }

            continueButton(isEnabled: true, isHard: false) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                let trimmed = newName.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { showNameError = true; return }
                showNameError = false
                let profile = PlayerProfile(name: trimmed)
                store.add(profile)
                assignAndContinue(profile)
            }
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Existing Player List

    private var existingPlayerList: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(filteredProfiles) { profile in
                        PlayerProfileCard(
                            profile: profile,
                            isSelected: selectedExisting?.id == profile.id,
                            onTap: {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                selectedExisting = profile
                            },
                            onRename: { newName in
                                var updated = profile
                                updated.name = newName
                                store.update(updated)
                                if selectedExisting?.id == profile.id { selectedExisting = updated }
                            },
                            onDelete: {
                                if selectedExisting?.id == profile.id { selectedExisting = nil }
                                store.delete(profile)
                            }
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
            .frame(maxHeight: .infinity)

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                guard let p = selectedExisting else { return }
                assignAndContinue(p)
            } label: {
                Text(selectedExisting == nil ? "SELECT A PLAYER" : "CONTINUE →")
                    .font(.system(size: 15, weight: .black))
                    .tracking(2)
                    .foregroundColor(Color(hex: "EFEFEB"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        Group {
                            if selectedExisting == nil {
                                AnyView(Color(hex: "1a1a1a").opacity(0.20))
                            } else {
                                AnyView(LinearGradient(
                                    colors: [Color(hex: "2d2d2d"), Color(hex: "1a1a1a")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                            }
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(
                        color: selectedExisting == nil ? .clear : Color(hex: "1a1a1a").opacity(0.28),
                        radius: 14, x: 0, y: 6
                    )
            }
            .buttonStyle(NBButtonStyle())
            .disabled(selectedExisting == nil)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
    }

    // MARK: - Shared Continue Button

    private func continueButton(isEnabled: Bool, isHard: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("CONTINUE →")
                .font(.system(size: 15, weight: .black))
                .tracking(2)
                .foregroundColor(Color(hex: "EFEFEB"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    LinearGradient(
                        colors: isHard
                            ? [Color(hex: "d44433"), Color(hex: "C0392B")]
                            : [Color(hex: "2d2d2d"), Color(hex: "1a1a1a")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(
                    color: isHard
                        ? Color(hex: "C0392B").opacity(0.35)
                        : Color(hex: "1a1a1a").opacity(0.28),
                    radius: 14, x: 0, y: 6
                )
        }
        .buttonStyle(NBButtonStyle())
    }

    // MARK: - Navigation

    private func assignAndContinue(_ profile: PlayerProfile) {
        if playerNumber == 1 {
            appState.player1 = profile
            if appState.isVsComputer {
                appState.player2 = appState.computerProfile
                appState.screen = .chooseXO
            } else {
                appState.screen = .setupPlayer(2)
            }
        } else {
            appState.player2 = profile
            appState.screen = .chooseXO
        }
    }
}

// MARK: - Glow Step Pill

private struct GlowStepPill: View {
    let number: String
    let label: String
    let isActive: Bool
    let isDone: Bool

    @State private var pulse = false

    var body: some View {
        HStack(spacing: 7) {
            ZStack {
                if isActive {
                    Circle()
                        .fill(Color(hex: "1a1a1a").opacity(pulse ? 0.22 : 0.08))
                        .frame(width: 36, height: 36)
                        .blur(radius: 8)
                }
                Circle()
                    .fill(
                        isActive ? Color(hex: "1a1a1a") :
                        isDone   ? Color(hex: "1a1a1a").opacity(0.45) :
                                   Color(hex: "1a1a1a").opacity(0.12)
                    )
                    .frame(width: 22, height: 22)
                    .shadow(
                        color: isActive ? Color(hex: "1a1a1a").opacity(0.45) : .clear,
                        radius: 8, x: 0, y: 2
                    )
                if number.count > 1 {
                    Text(number)
                        .font(.system(size: 12))
                } else {
                    Text(number)
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(
                            isActive || isDone ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a").opacity(0.4)
                        )
                }
            }
            Text(label)
                .font(.system(size: 10, weight: .black))
                .tracking(0.8)
                .foregroundColor(
                    isActive ? Color(hex: "1a1a1a") :
                    isDone   ? Color(hex: "1a1a1a").opacity(0.4) :
                               Color(hex: "1a1a1a").opacity(0.25)
                )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(isActive ? Color(hex: "1a1a1a").opacity(0.09) : Color.clear)
        )
        .overlay(
            Capsule()
                .stroke(
                    isActive ? Color(hex: "1a1a1a").opacity(pulse ? 0.32 : 0.14) : Color.clear,
                    lineWidth: 1.5
                )
        )
        .shadow(
            color: isActive ? Color(hex: "1a1a1a").opacity(pulse ? 0.14 : 0.05) : .clear,
            radius: 10, x: 0, y: 3
        )
        .scaleEffect(isActive ? 1.05 : 1.0)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isActive)
        .onAppear {
            guard isActive else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onChange(of: isActive) { active in
            if active {
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            } else {
                withAnimation(.easeInOut(duration: 0.3)) { pulse = false }
            }
        }
    }
}

// MARK: - Player Profile Card

struct PlayerProfileCard: View {
    let profile: PlayerProfile
    let isSelected: Bool
    let onTap: () -> Void
    let onRename: (String) -> Void
    let onDelete: () -> Void

    @State private var showRename = false
    @State private var showDeleteConfirm = false
    @State private var editedName = ""

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onTap) {
                HStack(spacing: 14) {
                    ZStack {
                        if isSelected {
                            Circle()
                                .fill(Color(hex: "1a1a1a").opacity(0.18))
                                .frame(width: 62, height: 62)
                                .blur(radius: 10)
                        }
                        Circle()
                            .fill(isSelected ? Color(hex: "1a1a1a") : Color(hex: "1a1a1a").opacity(0.08))
                            .frame(width: 46, height: 46)
                            .shadow(
                                color: isSelected ? Color(hex: "1a1a1a").opacity(0.38) : .clear,
                                radius: 8, x: 0, y: 3
                            )
                        Text(String(profile.name.prefix(1)).uppercased())
                            .font(.system(size: 19, weight: .black))
                            .foregroundColor(isSelected ? Color(hex: "EFEFEB") : Color(hex: "1a1a1a"))
                    }
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(profile.name)
                            .font(.system(size: 16, weight: .black))
                            .foregroundColor(Color(hex: "1a1a1a"))
                        HStack(spacing: 10) {
                            statBadge("W", value: profile.wins,   color: Color(hex: "27AE60"))
                            statBadge("L", value: profile.losses, color: Color(hex: "C0392B"))
                            statBadge("D", value: profile.draws,  color: Color(hex: "1a1a1a").opacity(0.4))
                        }
                    }

                    Spacer()

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundColor(isSelected ? Color(hex: "1a1a1a") : Color(hex: "1a1a1a").opacity(0.18))
                        .scaleEffect(isSelected ? 1.12 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .buttonStyle(NBButtonStyle())

            HStack(spacing: 8) {
                Button {
                    editedName = profile.name
                    showRename = true
                } label: {
                    Label("Rename", systemImage: "pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: "1a1a1a").opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(hex: "1a1a1a").opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }

                Button {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete", systemImage: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: "C0392B"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(hex: "C0392B").opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(isSelected
                    ? Color(hex: "1a1a1a").opacity(0.07)
                    : Color(hex: "1a1a1a").opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isSelected ? Color(hex: "1a1a1a").opacity(0.28) : Color.clear, lineWidth: 2.0)
        )
        .shadow(
            color: isSelected ? Color(hex: "1a1a1a").opacity(0.15) : .clear,
            radius: 16, x: 0, y: 6
        )
        .scaleEffect(isSelected ? 1.015 : 1.0)
        .animation(.spring(response: 0.35, dampingFraction: 0.65), value: isSelected)
        .sheet(isPresented: $showRename) {
            RenameSheet(name: $editedName) {
                let t = editedName.trimmingCharacters(in: .whitespaces)
                if !t.isEmpty { onRename(t) }
                showRename = false
            }
        }
        .alert("Delete \(profile.name)?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { onDelete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All stats will be lost. This cannot be undone.")
        }
    }

    private func statBadge(_ label: String, value: Int, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 10, weight: .black))
                .foregroundColor(Color(hex: "1a1a1a").opacity(0.3))
            Text("\(value)")
                .font(.system(size: 12, weight: .black))
                .foregroundColor(color)
        }
    }
}
