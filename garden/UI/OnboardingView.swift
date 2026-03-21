//
//  OnboardingView.swift
//  garden
//
//  Full onboarding flow teaching plant → grow → harvest → bouquet gifting.
//

import SwiftUI
import SpriteKit

struct OnboardingView: View {
    @EnvironmentObject var appStore: AppStore
    @EnvironmentObject var gardenStore: GardenStore

    @State private var gardenNameInput: String = ""
    @State private var partnerInput: String = ""
    @State private var growthReady = false
    @State private var showHarvestToast = false

    @State private var scene: GardenScene = {
        let s = GardenScene(size: CGSize(width: 320, height: 420))
        s.scaleMode = .resizeFill
        s.store = .shared
        s.configureOnboarding(for: .firstPlotReveal)
        return s
    }()

    var body: some View {
        ZStack {
            Color(red: 30/255, green: 65/255, blue: 14/255)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                progressHeader
                content
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)

            if showHarvestToast {
                VStack {
                    Spacer()
                    HStack(spacing: 10) {
                        Image("tulip_item")
                            .resizable()
                            .interpolation(.none)
                            .frame(width: 24, height: 24)
                        Text("Harvested +1 Tulip")
                            .font(.subheadline.bold())
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 48)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            scene.store = gardenStore
            scene.appStore = appStore
            appStore.selectedSeedId = PlantDef.tulip.rawValue
            attachSceneCallbacksIfNeeded()
            applySceneConfiguration(for: appStore.onboardingStep)

            if gardenNameInput.isEmpty, !appStore.gardenName.isEmpty {
                gardenNameInput = appStore.gardenName
            }
        }
        .onChange(of: appStore.onboardingStep) { _, step in
            applySceneConfiguration(for: step)
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Step \(appStore.onboardingStep.progressIndex)/\(appStore.onboardingStep.totalCount)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            ProgressView(
                value: Double(appStore.onboardingStep.progressIndex),
                total: Double(appStore.onboardingStep.totalCount)
            )
            .tint(.green)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch appStore.onboardingStep {
        case .welcome:
            welcomeScreen
        case .nameGarden:
            nameGardenScreen
        case .firstPlotReveal:
            firstPlotRevealScreen
        case .guidedPlanting:
            guidedPlantingScreen
        case .acceleratedGrowth:
            acceleratedGrowthScreen
        case .harvestTutorial:
            harvestScreen
        case .bouquetGoal:
            bouquetGoalScreen
        case .partnerInvite:
            partnerInviteScreen
        case .transitionHome:
            transitionHomeScreen
        }
    }

    private var welcomeScreen: some View {
        VStack(spacing: 18) {
            Spacer()

            Text("🌱")
                .font(.system(size: 52))
            Text("Welcome to Couples Garden")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text("A calm little ritual: plant, grow, harvest, then send bouquets to someone you love.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                Text("Plant → Grow → Harvest → Gift")
                    .font(.headline)
                Text("2–3 minutes to learn the loop")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 6)

            Spacer()

            primaryButton("Begin") {
                appStore.advanceOnboarding()
            }
        }
    }

    private var nameGardenScreen: some View {
        VStack(spacing: 18) {
            Spacer()

            Text("Name your garden")
                .font(.title2.bold())

            TextField("Our Little Garden", text: $gardenNameInput)
                .textFieldStyle(.roundedBorder)

            Text("This will appear at the top of your garden home.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()

            primaryButton("Continue") {
                appStore.gardenName = gardenNameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "Our Garden"
                    : gardenNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
                appStore.advanceOnboarding()
            }
        }
    }

    private var firstPlotRevealScreen: some View {
        VStack(spacing: 14) {
            Text("Your first plot")
                .font(.title2.bold())

            Text("A tiny patch of soil appears. This is where your first tulip will grow.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            tutorialSceneCard

            primaryButton("Reveal my first plot") {
                appStore.advanceOnboarding()
            }
        }
    }

    private var guidedPlantingScreen: some View {
        VStack(spacing: 14) {
            Text("Guided planting")
                .font(.title2.bold())

            Text("Tap the single soil tile to plant a tulip seed.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            tutorialSceneCard

            Text("Only tulips are available during onboarding.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var acceleratedGrowthScreen: some View {
        VStack(spacing: 14) {
            Text("Accelerated growth")
                .font(.title2.bold())

            Text("A gentle magical breeze speeds up your tulip's growth.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            tutorialSceneCard

            if growthReady {
                primaryButton("My tulip is ready") {
                    appStore.advanceOnboarding()
                }
            } else {
                Text("Growing...")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
    }

    private var harvestScreen: some View {
        VStack(spacing: 14) {
            Text("Harvest tutorial")
                .font(.title2.bold())

            Text("Tap the fully grown tulip to harvest it.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            tutorialSceneCard

            Text("You’ll briefly see it added to inventory.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var bouquetGoalScreen: some View {
        let currentTulips = max(1, min(appStore.tulipCount, 3))

        return VStack(spacing: 16) {
            Spacer()

            Text("Bouquet goal")
                .font(.title2.bold())

            Text("Collect 3 tulips to craft your first bouquet gift.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 8) {
                ProgressView(value: Double(currentTulips), total: 3)
                    .tint(.pink)
                Text("\(currentTulips)/3 tulips")
                    .font(.headline)
            }
            .padding(14)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("Later, bouquets can be sent to your partner from home.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            primaryButton("Continue") {
                appStore.advanceOnboarding()
            }
        }
    }

    private var partnerInviteScreen: some View {
        VStack(spacing: 16) {
            Spacer()

            Text("Invite your partner")
                .font(.title2.bold())

            Text("Add their code now, or skip and invite them later.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("Partner code (optional)", text: $partnerInput)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.characters)

            primaryButton("Continue") {
                let trimmed = partnerInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    appStore.partnerCode = trimmed
                }
                appStore.advanceOnboarding()
            }

            Button("Not now") {
                appStore.advanceOnboarding()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)

            Spacer()
        }
    }

    private var transitionHomeScreen: some View {
        VStack(spacing: 18) {
            Spacer()

            Text("✨ Your garden is ready")
                .font(.title.bold())

            Text("You planted, grew, and harvested your first tulip. Let’s head home.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            primaryButton("Enter Home") {
                appStore.completeOnboarding()
            }
        }
    }

    private var tutorialSceneCard: some View {
        SpriteView(scene: scene)
            .frame(maxWidth: .infinity)
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.black.opacity(0.15), lineWidth: 1)
            )
    }

    @ViewBuilder
    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.green)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func attachSceneCallbacksIfNeeded() {
        scene.onTutorialPlantPlaced = {
            DispatchQueue.main.async {
                if appStore.onboardingStep == .guidedPlanting {
                    appStore.advanceOnboarding()
                }
            }
        }

        scene.onTutorialPlantReady = {
            DispatchQueue.main.async {
                growthReady = true
            }
        }

        scene.onTutorialHarvested = {
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.2)) {
                    showHarvestToast = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    withAnimation(.easeIn(duration: 0.2)) {
                        showHarvestToast = false
                    }
                    if appStore.onboardingStep == .harvestTutorial {
                        appStore.advanceOnboarding()
                    }
                }
            }
        }

        scene.onHarvestedItem = { _, _ in }
    }

    private func applySceneConfiguration(for step: AppStore.OnboardingStep) {
        switch step {
        case .firstPlotReveal, .guidedPlanting, .acceleratedGrowth, .harvestTutorial:
            scene.configureOnboarding(for: step)
        default:
            break
        }

        if step != .acceleratedGrowth {
            growthReady = false
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppStore())
        .environmentObject(GardenStore.shared)
}
