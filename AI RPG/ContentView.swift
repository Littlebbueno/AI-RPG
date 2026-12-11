//
//  ContentView.swift
//  AI RPG
//

import SwiftUI

/// Root view: owns the game flow and shows the screen for the current stage.
struct ContentView: View {
    @State private var flow = GameFlow()

    var body: some View {
        Group {
            switch flow.stage {
            case .title:
                TitleView(onStart: flow.advance)
            case .teach, .train, .test, .wrapUp:
                StagePlaceholderView(stage: flow.stage, onNext: flow.advance)
            }
        }
        .animation(.default, value: flow.stage)
    }
}

/// Temporary screen for stages whose scene is not built yet.
struct StagePlaceholderView: View {
    let stage: GameStage
    let onNext: () -> Void

    private var identifierName: String {
        switch stage {
        case .title: "title"
        case .teach: "teach"
        case .train: "train"
        case .test: "test"
        case .wrapUp: "wrapUp"
        }
    }

    private var displayName: String {
        switch stage {
        case .title: "Title"
        case .teach: "Teach"
        case .train: "Train"
        case .test: "Test"
        case .wrapUp: "Wrap-up"
        }
    }

    var body: some View {
        ZStack {
            AIRPGTheme.Palette.cream.ignoresSafeArea()
            VStack(spacing: AIRPGTheme.Spacing.l) {
                Text(displayName)
                    .font(AIRPGTheme.Typography.title)
                    .foregroundStyle(AIRPGTheme.Palette.ink)
                Text("Coming soon")
                    .font(AIRPGTheme.Typography.body)
                    .foregroundStyle(AIRPGTheme.Palette.dusk)
                Button(action: onNext) {
                    Text("Next")
                }
                .buttonStyle(PixelButtonStyle())
                .accessibilityIdentifier("placeholder.next")
            }
            .padding(AIRPGTheme.Spacing.m)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("placeholder.\(identifierName)")
    }
}

#Preview {
    ContentView()
}
