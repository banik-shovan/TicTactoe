# Tic Tac Toe — iOS App

SwiftUI-based Tic Tac Toe game for iPhone with player profiles, stats tracking, AI opponent, AdMob ads, and in-app purchase.

---

## Project Structure

```
Tic Tac toe/
├── Tic_Tac_toeApp.swift       — App entry point
├── ContentView.swift           — Root screen router (switches between screens)
├── AppState.swift              — Global navigation + game settings state
│
├── Models.swift                — All data models (PlayerProfile, GameResult, SoundEffect, etc.)
├── ProfileStore.swift          — Saves/loads player profiles to UserDefaults (JSON)
│
├── WelcomeView.swift           — Home screen: mode selection, board size, timer toggle, stats
├── PlayerSetupView.swift       — Player name entry (new player) or profile selection (existing)
├── ChooseXOView.swift          — Pick which player is X and which is O before starting
├── GameView.swift              — Main game board screen + result navigation logic
├── GameViewModel.swift         — All game logic: board state, win detection, AI, timer
├── ResultView.swift            — Win / Draw / Loss result screen with confetti/particles
│
├── StatsView.swift             — AllStatsView (leaderboard sheet) + PlayerStatsView (individual)
├── SplashView.swift            — Launch splash screen
├── NavBar.swift                — Shared navigation bar component
├── ChooseXOView.swift          — Symbol assignment screen
├── Helpers.swift               — Extension helpers (Color hex, placeholder TextField, etc.)
│
├── SoundManager.swift          — AVAudioEngine-based sound system (synthesised PCM tones)
├── HapticsManager.swift        — UIImpactFeedbackGenerator wrapper
│
├── AdMobs/
│   ├── AdMobManager.swift
│   ├── AdMobManagerDelegate.swift
│   ├── AdMobCapable.swift
│   ├── AdUnitIDs.swift         — AdMob unit ID constants
│   ├── RSAdType.swift
│   └── SwiftUIAdMob/
│       ├── BannerAdView.swift          — SwiftUI wrapper for GADBannerView
│       ├── InterstitialAdManager.swift — Loads + presents interstitial ads
│       └── ATTAuthorization.swift      — App Tracking Transparency prompt
│
├── Purchase/
│   ├── RSPurchaseManager.swift         — StoreKit singleton (isSubscribed flag)
│   ├── RSPurchaseID.swift              — Product ID constants
│   ├── RSPurchaseError.swift
│   ├── RSPurchaseManagerDelegate.swift
│   └── RSPurchaseProduct.swift
│
├── PurchaseView.swift          — Paywall / subscription screen
├── WebView.swift               — WKWebView wrapper (privacy policy / terms)
└── ReachabilityManager.swift   — Network reachability check
```

---

## Screens & Navigation Flow

```
SplashView
    └── WelcomeView  (appState.screen = .welcome)
            ├── AllStatsView  (sheet — leaderboard)
            │       └── tap row → PlayerStatsView
            │
            └── [select mode: 2P / VS Computer / Hardest]
                    └── PlayerSetupView (player 1)  (.setupPlayer(1))
                            ├── New Player tab  → enter name → create profile
                            └── Existing tab    → pick saved profile
                                    └── PlayerSetupView (player 2)  (.setupPlayer(2))
                                            └── ChooseXOView  (.chooseXO)
                                                    └── GameView  (.game)
                                                            └── ResultView  (.result)
                                                                    ├── PLAY AGAIN → GameView
                                                                    ├── CHANGE PLAYERS → ChooseXOView
                                                                    └── MAIN MENU → WelcomeView
```

---

## Key Classes & Their Roles

### `AppState` (ObservableObject)
Holds the current screen, game mode flags, selected players, and board size.
- `screen: AppScreen` — drives ContentView's switch statement
- `player1 / player2: PlayerProfile?` — set during setup
- `xProfile / oProfile: PlayerProfile?` — set in ChooseXOView, used throughout game + result
- `isVsComputer`, `isHardMode`, `boardSize`, `timerEnabled`

### `GameViewModel` (@MainActor ObservableObject)
All game state and logic lives here.
- `board: [BoardPlayer?]` — flat array, size = boardSize²
- `result: GameResult` — `.playing` / `.won(player, winLine)` / `.draw`
- `isPredictedDraw: Bool` — true when every winning line is blocked before board is full
- `evaluateBoard()` — called after every move; checks win → full board → all-lines-dead
- `AI.bestMove(...)` — dispatched to a background Task; uses Minimax (3×3) or MCTS (4×4, 5×5)
- `reset(startNew:)` — clears board and rebuilds `cachedLines`

### `ProfileStore` (ObservableObject)
Simple persistence layer wrapping `UserDefaults`.
- Stores `[PlayerProfile]` encoded as JSON under key `ttt_profiles`
- `add / update / delete` methods

### `PlayerProfile` (Codable struct)
- Stats: `wins`, `losses`, `draws`, `winsVsHuman`, `winsVsNormal`, `winsVsHard`, etc.
- `totalGames` and `winRate` are computed
- Computer profile is a temporary `PlayerProfile` (NOT saved to store)

---

## AI System

Located inside `GameViewModel.swift` as a private `AI` enum.

| Board size | Algorithm | Notes |
|---|---|---|
| 3×3 | Minimax + Alpha-Beta | Full search (max 9 moves) — perfect play |
| 4×4 | MCTS (Monte Carlo Tree Search) | 0.6 s time budget, UCB1 selection |
| 5×5 | MCTS | Same as 4×4 |

**Normal difficulty** uses a heuristic: win immediately → block opponent → centre → setup → corner → random.

**Predicted Draw** detection: `allLinesDead()` scans all win lines; if every line contains at least one X and one O it is permanently blocked → game ends as draw early.

---

## Sound System

`SoundManager` uses `AVAudioEngine` with synthesised PCM sine-wave tones — no audio files needed.

**Why not `AudioServicesPlaySystemSound`?**
System sound IDs are undocumented, play at ringer volume, and are often inaudible or missing on physical devices. `AVAudioEngine` plays at media volume regardless of the silent/ringer switch.

**How it works:**
1. `buildGraph()` runs at app launch — attaches one `AVAudioPlayerNode` per effect and connects it to `engine.mainMixerNode` (this implicitly creates the `outputNode` — required before `engine.start()` can be called without crashing).
2. `engine.start()` is called lazily on the first `play()`, after the graph is complete and `AVAudioSession` is active.
3. Each `SoundEffect` has `frequency`, `harmonic`, `duration`, `volume` properties used to generate a PCM buffer with an ADSR envelope.

| Effect | Frequency | Character |
|---|---|---|
| `.tap` | 880 Hz | Short bright click |
| `.win` | 660 + 990 Hz | Two-tone triumphant chord |
| `.draw` | 440 + 550 Hz | Neutral / slightly dissonant |
| `.lose` | 275 Hz | Low, somber |

**Free sound resources** (if you want real audio files instead of synth):
- freesound.org (Creative Commons)
- mixkit.co (no attribution needed)
- pixabay.com/sound-effects (no attribution needed)
- zapsplat.com (free account)
- opengameart.org (game-specific)

---

## Ads & Purchases

- **Banner ad** — shown at the bottom of `GameView` and `ResultView` when NOT subscribed
- **Interstitial ad** — shown between games (in `setupAndStartGame()` and "Play Again")
- `RSPurchaseManager.isSubscribed` — if `true`, all ads are hidden
- `PurchaseView` is shown as a `fullScreenCover` on first launch from `WelcomeView`

---

## Bugs Fixed (Session Summary)

### 1. Stats leaderboard sheet clipped (half-screen)
**File:** `StatsView.swift` → `AllStatsView`
**Fix:** Added `.presentationDetents([.large])` — sheet now always opens full-screen.

### 2. Existing player list not scrollable in PlayerSetupView
**File:** `PlayerSetupView.swift`
**Fix:**
- Added `.frame(maxHeight: .infinity, alignment: .top)` to `humanSetup` in the body so it fills the remaining screen height after the top bar.
- Added `.frame(maxHeight: .infinity)` to the `ScrollView` inside `existingPlayerList` so SwiftUI gives it a bounded height to scroll within.

### 3. Result screen not showing after a new player's first game
**File:** `GameView.swift`
**Fix:** Changed `onChange(of: game.result)` from the no-parameter form (reads `game.result` at render time — may be stale) to the two-parameter form `{ _, newResult in }`. Also changed `saveResult()` to accept the result value instead of re-reading `game.result`, preventing a race condition where the property could already be `.playing` again by the time the closure reads it.

### 4. Predicted draw freezes — result screen never appears
**File:** `GameView.swift`
**Root cause:** `isPredictedDraw = true` and `result = .draw` are set in the same synchronous call. SwiftUI batches both `@Published` changes into one render cycle and may fire the two `onChange` closures in an unpredictable order. If `onChange(of: game.result)` loses the race or fires first with `game.isPredictedDraw` still false, navigation is not guaranteed.
**Fix:**
- Added `@State private var resultSaved = false` flag.
- Extracted `scheduleResult(_ result:)` helper: saves stats + creates the 1.8 s navigation task — but only if `resultSaved` is still `false`. Sets the flag immediately.
- **Both** `onChange(of: game.result)` AND `onChange(of: game.isPredictedDraw)` call `scheduleResult`. Whichever fires first wins; the second is a no-op.
- `showDrawBanner` and `resultSaved` are reset in the `.playing` branch so a fresh game starts clean.

### 5. Sound silent / wrong on physical device
**File:** `SoundManager.swift`, `Models.swift`, `WelcomeView.swift`
**Root cause:** `AudioServicesPlaySystemSound` uses undocumented system-sound IDs that play at ringer volume and are often inaudible or unavailable on real hardware.
**Fix:** Complete rewrite of `SoundManager` using `AVAudioEngine` with synthesised PCM tones. Session category set to `.ambient + mixWithOthers`. Graph built before engine start to avoid the `inputNode/outputNode nullptr` crash.

### 6. AVAudioEngine crash on launch
**Error:** `required condition is false: inputNode != nullptr || outputNode != nullptr`
**Cause:** The previous `SoundManager` called `engine.start()` in `init()` before any player nodes were attached. The `outputNode` only exists after something is connected to `mainMixerNode` — with an empty graph the internal assertion fails as an `NSException` (not catchable with `try?`).
**Fix:** `buildGraph()` now runs in `init()` (attaches + connects all nodes, creating `outputNode`). `engine.start()` is deferred to the first `play()` call via `ensureRunning()`.

---

## Things to Know / Watch Out For

- **Computer profile is never saved to store.** `computerProfile` is a computed property that generates a fresh `PlayerProfile` UUID every time. Its stats are incremented in memory for the current result display but not persisted.
- **`resultSaved` must be reset on every game reset.** It is reset in `onChange(of: game.result) { .playing }` which fires when `game.reset()` sets `result = .playing`.
- **`showDrawBanner` persists across rounds** if not explicitly reset. It is now reset in the `.playing` onChange branch.
- **`GameResult.Equatable`** ignores the winning line indices: `.won(.x, [0,1,2]) == .won(.x, [3,4,5])` is `true`. This is intentional for SwiftUI change detection but means `onChange` won't re-fire if the same player wins with a different line without going through `.playing` first (which never happens in practice).
- **MCTS for 4×4/5×5** runs on a detached background Task for 0.6 s. The result is discarded if `computerTask` was cancelled by `reset()` before the move is placed.
- **`PurchaseView`** is shown every app launch (`@State private var showPurchase = true`). This resets each time `WelcomeView` is recreated (screen returns to `.welcome`).
