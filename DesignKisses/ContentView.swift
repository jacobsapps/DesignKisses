//
//  ContentView.swift
//  DesignKisses
//
//  Created by Jacob Bartlett on 12/06/2026.
//

import SwiftUI

private let surface = Color(red: 0.94, green: 0.94, blue: 0.96)
private let cardSurface = Color.white

// MARK: - Grain

extension View {
    /// Animated film grain at 12fps — lower frame rates read as grain, not static.
    func grain(_ amount: Double) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { context in
            // Wrap wall-clock time to a short loop: huge sin() arguments
            // degrade into visible patterning at GPU float precision.
            let time = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 24)
            self.colorEffect(ShaderLibrary.grain(.float(Float(amount)), .float(Float(time))))
        }
    }
}

// MARK: - Model

struct Item: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let detail: String
    let icon: String
    let tint: Color
}

extension Item {
    static let samples: [Item] = [
        Item(title: "Progressive blur", subtitle: "The real variableBlur, not the cheat",
             detail: "The usual trick — a fixed blur faded through a gradient mask — just ghosts sharp pixels through frost. This is the actual variableBlur CAFilter, the one Apple keeps for its own chrome. The radius itself ramps to zero.",
             icon: "drop.halffull", tint: .cyan),
        Item(title: "Film grain", subtitle: "One GPU hash per pixel",
             detail: "The background is a one-line fract(sin(dot)) hash, re-rolled 12 times a second. 60fps reads as static; 12fps reads as film. No texture lookup, no assets, nothing to ship.",
             icon: "sparkles", tint: .orange),
        Item(title: "AHAP patterns", subtitle: "Haptics as JSON",
             detail: "A tick, a rumble, a thud — hand-written as data, not code. Tap the button on this card and judge for yourself. (On the simulator you'll feel nothing, which is on you for reading this on the simulator.)",
             icon: "waveform", tint: .pink),
        Item(title: "Ramping dismiss", subtitle: "A buzz that tracks your finger",
             detail: "Discrete ticks at thresholds feel mechanical. Instead: one 60-second continuous event, steered frame-by-frame, so the buzz grows stronger and crisper the further you pull. Try it on this card.",
             icon: "hand.draw", tint: .mint),
        Item(title: "The feathered edge", subtitle: "Hiding radius quantisation",
             detail: "The variable blur quantises radius per row, and at small radii the steps read as a rough, pixelated edge. A second opacity gradient, knee-aligned with the first, dissolves them. You'd never know.",
             icon: "square.3.layers.3d", tint: .indigo),
        Item(title: "The scrim", subtitle: "Taming bloom at full radius",
             detail: "At maximum radius, bright content blooms straight through a pure blur like a torch through a bedsheet. A whisper of surface colour at the screen edge sorts it out without dimming the transition.",
             icon: "rectangle.tophalf.filled", tint: .yellow),
        Item(title: "Engine hygiene", subtitle: "Surviving CHHapticEngine resets",
             detail: "The system kills and reclaims the haptic engine roughly whenever it fancies. Auto-shutdown, a start() before every play, and a reset handler that rebuilds dead players keep it honest.",
             icon: "engine.combustion", tint: .red),
        Item(title: "Graceful degradation", subtitle: "Private API with a parachute",
             detail: "variableBlur is stringly-typed private API, so every step is guarded. If Apple ever pulls it, the header quietly degrades to a gradient-masked plain blur instead of rendering nothing. Probably fine.",
             icon: "lifepreserver", tint: .teal),
        Item(title: "Multiplier gotcha", subtitle: "Intensity control isn't absolute",
             detail: "Dynamic intensity control multiplies the event's baseline. Set the baseline to zero and every update multiplies into silence. Don't ask me how long that one took.",
             icon: "dial.high", tint: .purple),
        Item(title: "Wrapped time", subtitle: "Float precision on the GPU",
             detail: "Feed raw wall-clock time into sin() and GPU float precision turns your lovely noise into visible patterning. Wrap it to a 24-second loop and nobody's the wiser.",
             icon: "clock.arrow.circlepath", tint: .green),
        Item(title: "The backdrop sandwich", subtitle: "What a UIVisualEffectView really is",
             detail: "A system blur is secretly a stack: one backdrop view doing the actual blurring, then tint and vibrancy overlays supplying the grey wash. Zero the overlays, attach the filter to the backdrop, and the wash is gone.",
             icon: "square.2.layers.3d.bottom.filled", tint: .blue),
        Item(title: "The metallib gotcha", subtitle: "ShaderLibrary.default lies to you",
             detail: "ShaderLibrary.default resolves from the app bundle. Put your shader in a framework or SwiftPM module and the lookup finds nothing — the metallib lives in that bundle, so load it explicitly. Cheap lesson here, expensive in the wild.",
             icon: "shippingbox", tint: .brown),
    ]
}

// MARK: - Content

struct ContentView: View {
    @State private var selected: Item?

    var body: some View {
        ZStack {
            surface
                .ignoresSafeArea()
                .grain(0.04)

            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Item.samples) { item in
                        ItemRow(item: item)
                            .onTapGesture {
                                Haptics.shared.tap()
                                withAnimation(.spring(duration: 0.35)) { selected = item }
                            }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 72) // start below the blur band so rows are sharp at rest
                .padding(.bottom, 40)
            }
            .overlay(alignment: .top) { header }

            if let item = selected {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture {
                        Haptics.shared.tap()
                        withAnimation(.spring(duration: 0.35)) { selected = nil }
                    }
                    .transition(.opacity)
                    .zIndex(1)

                DetailCard(item: item) {
                    withAnimation(.spring(duration: 0.35)) { selected = nil }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(2)
            }
        }
        .preferredColorScheme(.light)
    }

    private var header: some View {
        Text("Design Kisses")
            .font(.system(.headline, design: .rounded))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background {
                ProgressiveBlur(maxRadius: 28)
                    .padding(.top, -16)
                    .padding(.bottom, -64)
                    .ignoresSafeArea(edges: .top)
            }
            .allowsHitTesting(false)
    }
}

// MARK: - Row

struct ItemRow: View {
    let item: Item

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: item.icon)
                .font(.title3)
                .foregroundStyle(item.tint)
                .frame(width: 44, height: 44)
                .background(item.tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                Text(item.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
                    .padding(.top, 2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
        .background(cardSurface, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
        .contentShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Detail card

struct DetailCard: View {
    let item: Item
    var onDismiss: () -> Void

    @State private var dragOffset: CGFloat = 0
    @State private var hapticActive = false

    private let commitThreshold: CGFloat = 130
    /// The haptic gets its own translation budget, beyond the commit
    /// threshold, so it keeps ramping past the point of no return.
    private let hapticBudget: CGFloat = 280

    var body: some View {
        VStack(spacing: 18) {
            Capsule()
                .fill(.black.opacity(0.15))
                .frame(width: 40, height: 5)

            Image(systemName: item.icon)
                .font(.system(size: 40))
                .foregroundStyle(item.tint)

            Text(item.title)
                .font(.system(.title2, design: .rounded).weight(.bold))

            Text(item.detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Haptics.shared.playAHAP("Buzz")
            } label: {
                Label("Play AHAP pattern", systemImage: "waveform")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(item.tint)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(item.tint.opacity(0.18), in: Capsule())
            }
            .buttonStyle(.plain)

            Text("Pull down to bin this card — the buzz ramps with your drag")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(cardSurface, in: RoundedRectangle(cornerRadius: 32))
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .offset(y: dragOffset)
        .gesture(dragGesture)
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if !hapticActive {
                    hapticActive = true
                    Haptics.shared.beginDragHaptic()
                }
                let height = value.translation.height
                dragOffset = height > 0 ? height : height * 0.25 // rubber-band upward
                Haptics.shared.updateDragHaptic(progress: Float(max(0, height) / hapticBudget))
            }
            .onEnded { value in
                hapticActive = false
                let committed = value.translation.height > commitThreshold
                Haptics.shared.endDragHaptic(committed: committed)
                if committed {
                    onDismiss()
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        dragOffset = 0
                    }
                }
            }
    }
}

#Preview {
    ContentView()
}
