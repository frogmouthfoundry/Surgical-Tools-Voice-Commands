//
//  HandModelApp.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 16/10/25.
//

import SwiftUI

@main
struct ToolChangeApp: App {
    
    @State private var appModel = AppModel()
    @State private var avPlayerViewModel = AVPlayerViewModel()
    
    var body: some Scene {
        WindowGroup {
            MainView()
                .environment(appModel)
        }
        
        WindowGroup(id: "SpeechWindow") {
            SpeechContentView()
                .environment(appModel)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 400, height: 600)
        .defaultWindowPlacement { content, context in
            if let contentWindow = context.windows.first(
                where: { $0.id == "content" }) {
                WindowPlacement(.leading(contentWindow))
            } else {
                WindowPlacement()
            }
        }
        
        ImmersiveSpace(id: "ToolTrackingScene") {
            ToolImmersiveView()
                .environment(appModel)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                    appModel.toolImmersiveSpaceState = .open
                    appModel.openImmersiveID = "ToolTrackingScene"
                    avPlayerViewModel.play()
                }
                .onDisappear {
                    appModel.immersiveSpaceState = .closed
                    appModel.toolImmersiveSpaceState = .closed
                    appModel.openImmersiveID = ""
                    avPlayerViewModel.reset()
                }
        }
        .immersionStyle(selection: .constant(.mixed), in: .mixed)
        .upperLimbVisibility(.visible)
        .persistentSystemOverlays(.hidden)
    }
}
