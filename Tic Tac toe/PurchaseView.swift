

import SwiftUI

let PRIVACY_POLICY_URL = "https://appicaltd.com/privacy.html"
let TERMS_AND_CONDITIONS_URL = "https://appicaltd.com/terms.html"
let ABOUT_US_URL = "https://appicaltd.com/about.html"
let SUBSCRIPTION_URL = "https://appicaltd.com/subscription.html"
let REEL_CONFIG_FILE = "https://sites.google.com/view/appicaltd/reelconfigfile"



/// Pro purchase / paywall screen. Full-screen modal with a hero banner of
/// tumbled dice, a feature list, monthly vs yearly plans, and a subscribe
/// CTA. Dynamically matches the selected dice palette colors.
struct PurchaseView: View {
    let onClose: () -> Void

    @State private var plan: Plan = .halfYearly
    @State private var pressed = false
    @State private var purchased = false

    @StateObject var purchaseManager: RSPurchaseManager = RSPurchaseManager.shared
    
    // WebView presentation state
    @State private var showWebView = false
    @State private var webViewURL = ""
    @State private var webViewTitle = ""
    
    // Alert state
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    
    enum Plan { case monthly, halfYearly }

    // Dynamic colors based on selected palette
    var paletteColors: [Color]  = [Color(hex: "EFEFEB"), Color(hex: "C0392B")]
    private var primaryColor: Color { paletteColors.first ?? Color(hex: "EFEFEB") }
    private var secondaryColor: Color { paletteColors.count > 1 ? paletteColors[1] : Color(hex: "C0392B") }
    private var accentColor: Color { paletteColors.count > 2 ? paletteColors[2] : primaryColor }
    private var bgColor: Color { Color(hex: "1a1a1a") }
    
    private var subscribeButtonText: String {
        let products = purchaseManager.getAllProducts()
        if products.isEmpty {
            return plan == .halfYearly ? "Subscribe for $3.99" : "Subscribe for $0.99"
        } else {
            return plan == .halfYearly ? "Try Free & Subscribe" : "Subscribe Monthly"
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                bgColor.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Dynamic hero banner
                    PurchaseTTTHeroBanner(primaryColor: primaryColor, secondaryColor: secondaryColor, bgColor: bgColor)
                        .frame(height: max(160, geometry.size.height * 0.25))

                    // Main content with flexible spacing
                    VStack(spacing: 0) {
                        titleBlock
                            .padding(.horizontal, max(24, geometry.size.width * 0.06))
                        
                        if geometry.size.height > 700 {
                            hairline.padding(.horizontal, max(24, geometry.size.width * 0.06))
                        }
                        
                        featuresBlock
                            .padding(.horizontal, max(24, geometry.size.width * 0.06))
                        
                        Spacer(minLength: 8)
                        
                        pricingBlock
                            .padding(.horizontal, max(24, geometry.size.width * 0.06))
                            .frame(maxWidth: min(500, geometry.size.width))
                        
                        ctaBlock
                            .padding(.horizontal, max(24, geometry.size.width * 0.06))
                            .frame(maxWidth: min(500, geometry.size.width))
                        
                        finePrintBlock
                            .padding(.horizontal, max(24, geometry.size.width * 0.06))
                            .frame(maxWidth: min(500, geometry.size.width))
                    }
                    .frame(maxWidth: .infinity)
                }
                .ignoresSafeArea(edges: .top)

                closeButton
                    .padding(.top, geometry.safeAreaInsets.top > 20 ? 10 : 20)
                    .padding(.leading, 16)
            }
            .task {
                await purchaseManager.loadProducts()
                await updateSubacriptionStatus()
            }
            .fullScreenCover(isPresented: $showWebView) {
                NavigationStack {
                    WebView(url: webViewURL)
                        .navigationTitle(webViewTitle)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button("Done") {
                                    showWebView = false
                                }
                            }
                        }
                }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }

    // MARK: - Sections

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Text("Tic Tac Toe")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)
                    .tracking(-0.5)
                proBadge
                Spacer()
            }
            .padding(.top, 20)
            .padding(.bottom, 4)

            Text("Unlock the full experience")
                .font(.system(size: 14))
                .foregroundStyle(Color.white.opacity(0.5))
                .tracking(-0.1)
                .padding(.bottom, 20)
        }
    }

    private var proBadge: some View {
        HStack(spacing: 5) {
            Text("✦")
            Text("Pro")
        }
        .font(.system(size: 13, weight: .bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(gradient(primaryColor, secondaryColor))
        )
    }

    private var featuresBlock: some View {
        VStack(spacing: 0) {
            FeatureRow(text: "No ads during play", accentColor: secondaryColor)
            FeatureRow(text: "Timer mode unlocked", accentColor: secondaryColor)
            FeatureRow(text: "Player statistics unlocked", accentColor: secondaryColor)
        }
        .padding(.top, 18)
        .padding(.bottom, 6)
    }

    private var pricingBlock: some View {
        VStack(spacing: 10) {
            let products = purchaseManager.getAllProducts()
            
            if products.isEmpty {
                // Show default pricing when no products are loaded (no internet or loading)
                defaultPricingOptions
            } else {
                ForEach(products, id: \.id) { prod in
                    if prod.id == RSPurchaseID.MONTHLY_SUBS_ID {
                        PriceOption(
                            selected: plan == .monthly,
                            price: prod.displayPrice, period: prod.displayName,
                            sub: nil,
                            badge: nil,
                            accentColor: primaryColor
                        ) {
                            HapticsManager.shared.light()
                            plan = .monthly
                        }
                    }
                    if prod.id == RSPurchaseID.HALF_YEARLY_SUBS_ID {
                        PriceOption(
                            selected: plan == .halfYearly,
                            price: prod.displayPrice, period: prod.displayName,
                            sub: "3-day free trial",
                            badge: "Best Value",
                            accentColor: primaryColor
                        ) {
                            HapticsManager.shared.light()
                            plan = .halfYearly
                        }
                    }
                }
            }
        }
    }
    
    private var defaultPricingOptions: some View {
        VStack(spacing: 10) {
            // Default Monthly option
            PriceOption(
                selected: plan == .monthly,
                price: "$0.99",
                period: "month",
                sub: nil,
                badge: nil,
                accentColor: primaryColor
            ) {
                HapticsManager.shared.light()
                plan = .monthly
            }
            
            // Default Half-Yearly option
            PriceOption(
                selected: plan == .halfYearly,
                price: "$3.99",
                period: "6 months",
                sub: "3-day free trial",
                badge: "Best Value",
                accentColor: primaryColor
            ) {
                HapticsManager.shared.light()
                plan = .halfYearly
            }
        }
    }

    private var ctaBlock: some View {
        Group {
            if purchased {
                Text("✓ You're Pro!")
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.2)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(gradient(primaryColor.opacity(0.7), primaryColor))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                Button(action: subscribe) {
                    Text(subscribeButtonText)
                        .font(.system(size: 17, weight: .bold))
                        .tracking(-0.2)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(
                            pressed
                            ? gradient(primaryColor.opacity(0.7), primaryColor)
                            : gradient(primaryColor, secondaryColor)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(
                            color: pressed ? .clear : primaryColor.opacity(0.35),
                            radius: 12, x: 0, y: 4
                        )
                        .scaleEffect(pressed ? 0.97 : 1)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 20)
    }

    private var finePrintBlock: some View {
        VStack(spacing: 10) {
            Text("Subscription renews automatically. Cancel anytime.")
                .font(.system(size: 11))
                .foregroundStyle(Color.white.opacity(0.3))
                .multilineTextAlignment(.center)
                .padding(.bottom, 2)

            Button {
                HapticsManager.shared.light()
                restoreSubscription()
            } label: {
                Text("Restore Purchase")
                    .font(.system(size: 13))
                    .foregroundStyle(secondaryColor)
                    .underline()
            }
            .buttonStyle(.plain)

            HStack {
                Text("By subscribing, you agree to our ")
                    .font(.system(size: 11))
                    .foregroundColor(Color.white.opacity(0.28))
                
                Button("Terms of Service") {
                    HapticsManager.shared.light()
                    presentWebView(url: TERMS_AND_CONDITIONS_URL, title: "Terms of Service")
                }
                .font(.system(size: 11))
                .foregroundColor(secondaryColor)
                .buttonStyle(.plain)
                
                Text(" and ")
                    .font(.system(size: 11))
                    .foregroundColor(Color.white.opacity(0.28))
                
                Button("Privacy Policy") {
                    HapticsManager.shared.light()
                    presentWebView(url: PRIVACY_POLICY_URL, title: "Privacy Policy")
                }
                .font(.system(size: 11))
                .foregroundColor(secondaryColor)
                .buttonStyle(.plain)
            }
            .multilineTextAlignment(.center)
        }
        .padding(.top, 14)
        .padding(.bottom, max(28, UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.safeAreaInsets.bottom ?? 28))
    }

    private var closeButton: some View {
        Button {
            HapticsManager.shared.light()
            onClose()
        } label: {
            ZStack {
                Circle()
                    .fill(Color(hex: "EFEFEB"))
                    .shadow(color: .black.opacity(0.35), radius: 10, x: 0, y: 3)
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Color(hex: "1a1a1a"))
            }
            .frame(width: 36, height: 36)
        }
        .buttonStyle(.plain)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 1)
    }

    // MARK: - Actions

    private func subscribe() {
        HapticsManager.shared.medium()
        withAnimation(.easeInOut(duration: 0.18)) { pressed = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            HapticsManager.shared.rigid()
            Task {
                let products = purchaseManager.getAllProducts()
                
                // If no products are loaded, try to load them first
                if products.isEmpty {
                    await purchaseManager.loadProducts()
                }
                
                // Attempt the purchase
                await purchaseManager.purchase(plan == .halfYearly ? RSPurchaseID.HALF_YEARLY_SUBS_ID : RSPurchaseID.MONTHLY_SUBS_ID)
                await purchaseManager.checkSubscriptionStatus()
                
                withAnimation(.easeInOut(duration: 0.18)) {
                    if purchaseManager.isSubscribed {
                        pressed = false
                        purchased = true
                    } else {
                        pressed = false
                    }
                }
                
                withAnimation(.easeInOut(duration: 0.1)) {
                    if purchaseManager.isSubscribed {
                        onClose()
                    }
                }
            }
        }
    }
    
    private func restoreSubscription() {
        HapticsManager.shared.medium()
        withAnimation(.easeInOut(duration: 0.18)) { pressed = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            HapticsManager.shared.rigid()
            Task {
                // Actually restore purchases from App Store
                await purchaseManager.restorePurchases()
                // Then check subscription status
                await purchaseManager.checkSubscriptionStatus()
                
                withAnimation(.easeInOut(duration: 0.18)) {
                    pressed = false
                    if purchaseManager.isSubscribed {
                        purchased = true
                        // Show success message
                        alertTitle = "Restore Successful"
                        alertMessage = "Your subscription has been restored successfully!"
                        showAlert = true
                    } else {
                        // Show message when no previous purchases found
                        alertTitle = "No Previous Purchases"
                        alertMessage = "No previous purchases were found for this Apple ID."
                        showAlert = true
                    }
                }
                
                // Close the purchase view if subscription was restored
                if purchaseManager.isSubscribed {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        onClose()
                    }
                }
            }
        }
    }
    
    private func updateSubacriptionStatus() async {
        await purchaseManager.checkSubscriptionStatus()
        if purchaseManager.isSubscribed {
            pressed = false
            purchased = true
        }
    }
    
    private func presentWebView(url: String, title: String) {
        webViewURL = url
        webViewTitle = title
        showWebView = true
    }

    private func gradient(_ a: Color, _ b: Color) -> LinearGradient {
        LinearGradient(
            colors: [a, b],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }
}

// MARK: - Feature row

private struct FeatureRow: View {
    let text: String
    let accentColor: Color
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.18))
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(accentColor)
            }
            .frame(width: 28, height: 28)

            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(Color.white.opacity(0.88))
                .tracking(-0.1)
            Spacer()
        }
        .padding(.vertical, 10)
    }
}

// MARK: - Price option

private struct PriceOption: View {
    let selected: Bool
    let price: String
    let period: String
    let sub: String?
    let badge: String?
    let accentColor: Color
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                radio
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(price)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("/ \(period)")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.white.opacity(0.55))
                    }
                    if let sub {
                        Text(sub)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.4))
                    }
                }
                Spacer()
                if let badge { badgeView(badge) }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(selected
                          ? accentColor.opacity(0.12)
                          : Color.white.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        selected ? accentColor : Color.white.opacity(0.1),
                        lineWidth: 2
                    )
            )
            .animation(.easeInOut(duration: 0.18), value: selected)
        }
        .buttonStyle(.plain)
    }

    private var radio: some View {
        ZStack {
            Circle().fill(selected ? accentColor : .clear)
            Circle().strokeBorder(
                selected ? accentColor : Color.white.opacity(0.3),
                lineWidth: 2
            )
            if selected {
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(.black)
            }
        }
        .frame(width: 22, height: 22)
    }

    private func badgeView(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .tracking(0.3)
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: [accentColor, accentColor.opacity(0.7)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
            )
    }
}

// MARK: - Hero banner (Tic Tac Toe themed — dancing marks)

private struct PurchaseTTTHeroBanner: View {
    let primaryColor: Color
    let secondaryColor: Color
    let bgColor: Color

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Cream-to-dark gradient with red warmth rising from bottom
                LinearGradient(
                    colors: [primaryColor.opacity(0.18), primaryColor.opacity(0.08), .clear],
                    startPoint: .top,
                    endPoint:   .bottom
                )

                RadialGradient(
                    colors: [secondaryColor.opacity(0.28), secondaryColor.opacity(0.10), .clear],
                    center: UnitPoint(x: 0.5, y: 1.2),
                    startRadius: 0,
                    endRadius: geo.size.width * 0.8
                )

                // Dancing X (cream) and O (red) — same colors as WelcomeView hero
                DancingHeroMark(symbol: "✕", color: Color(hex: "EFEFEB"),
                                size: min(60, geo.size.width * 0.15),
                                floatY: -15, driftX: -5, rotate: -12,
                                scaleTarget: 1.12, duration: 2.2, delay: 0.0)
                    .position(x: geo.size.width * 0.12, y: geo.size.height * 0.60)

                DancingHeroMark(symbol: "○", color: Color(hex: "C0392B"),
                                size: min(50, geo.size.width * 0.13),
                                floatY: 15, driftX: 5, rotate: 10,
                                scaleTarget: 0.90, duration: 1.95, delay: 0.28)
                    .position(x: geo.size.width * 0.33, y: geo.size.height * 0.48)

                DancingHeroMark(symbol: "✕", color: Color(hex: "EFEFEB").opacity(0.80),
                                size: min(68, geo.size.width * 0.17),
                                floatY: -18, driftX: 4, rotate: -7,
                                scaleTarget: 1.08, duration: 2.4, delay: 0.5)
                    .position(x: geo.size.width * 0.57, y: geo.size.height * 0.66)

                DancingHeroMark(symbol: "○", color: Color(hex: "C0392B").opacity(0.85),
                                size: min(44, geo.size.width * 0.11),
                                floatY: 12, driftX: -4, rotate: 14,
                                scaleTarget: 0.93, duration: 1.85, delay: 0.14)
                    .position(x: geo.size.width * 0.78, y: geo.size.height * 0.43)

                DancingHeroMark(symbol: "✕", color: Color(hex: "EFEFEB").opacity(0.60),
                                size: min(54, geo.size.width * 0.14),
                                floatY: -11, driftX: 5, rotate: -16,
                                scaleTarget: 1.06, duration: 2.2, delay: 0.68)
                    .position(x: geo.size.width * 0.93, y: geo.size.height * 0.56)

                // Fade to background at bottom
                VStack {
                    Spacer()
                    LinearGradient(
                        colors: [.clear, bgColor],
                        startPoint: .top, endPoint: .bottom
                    )
                    .frame(height: min(70, geo.size.height * 0.30))
                }
            }
        }
        .clipped()
    }
}

// MARK: - Dancing mark (hero banner only — float + rotate, no drag)

private struct DancingHeroMark: View {
    let symbol:      String
    let color:       Color
    let size:        CGFloat
    let floatY:      CGFloat
    let driftX:      CGFloat
    let rotate:      Double
    let scaleTarget: CGFloat
    let duration:    Double
    let delay:       Double

    @State private var peak = false

    var body: some View {
        ZStack {
            // Ambient floor shadow
            Text(symbol)
                .font(.system(size: size, weight: .black))
                .foregroundColor(color.opacity(0.12))
                .blur(radius: 8)
                .offset(x: 4, y: 10)
                .scaleEffect(x: 1.0, y: 0.35)

            // 3-D extrude layers
            ForEach(1..<8, id: \.self) { i in
                Text(symbol)
                    .font(.system(size: size, weight: .black))
                    .foregroundColor(color.opacity(Double(8 - i) / 8.0 * 0.13))
                    .offset(x: CGFloat(-i) * 1.4, y: CGFloat(i) * 1.4)
            }

            // Front face
            Text(symbol)
                .font(.system(size: size, weight: .black))
                .foregroundColor(color)

            // Specular highlight
            Text(symbol)
                .font(.system(size: size, weight: .black))
                .foregroundColor(.white.opacity(0.24))
                .offset(x: -1.6, y: -2.2)
                .blendMode(.overlay)
        }
        .offset(x: peak ? driftX : 0, y: peak ? floatY : 0)
        .rotationEffect(.degrees(peak ? rotate : 0))
        .scaleEffect(peak ? scaleTarget : 1.0)
        .animation(
            .easeInOut(duration: duration).delay(delay).repeatForever(autoreverses: true),
            value: peak
        )
        .onAppear { peak = true }
    }
}

#Preview {
    PurchaseView(onClose: {}).preferredColorScheme(.dark)
}
