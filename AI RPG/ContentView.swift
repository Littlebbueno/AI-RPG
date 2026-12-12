//
//  ContentView.swift
//  AI RPG
//

import SwiftUI

/// Root view: owns the game flow and shows the screen for the current stage.
struct ContentView: View {
    @State private var flow = GameFlow(
        stage: GameStage.fromLaunchArguments(ProcessInfo.processInfo.arguments) ?? .title,
        // UI tests of other features pass -skipIntros so the opening story and Train's help intro
        // do not block them.
        hasSeenTrainIntro: ProcessInfo.processInfo.arguments.contains("-skipIntros"),
        hasSeenStory: ProcessInfo.processInfo.arguments.contains("-skipIntros"),
        skipsTeachIntro: ProcessInfo.processInfo.arguments.contains("-skipIntros"))

    var body: some View {
        Group {
            switch flow.stage {
            case .title:
                TitleView(onStart: flow.advance)
            case .story:
                StoryView(flow: flow)
            case .teach:
                TeachView(flow: flow)
            case .train:
                TrainView(flow: flow)
            case .test:
                TestView(flow: flow)
            case .wrapUp:
                WrapUpView(flow: flow)
            }
        }
        .animation(.default, value: flow.stage)
    }
}

#Preview {
    ContentView()
}
