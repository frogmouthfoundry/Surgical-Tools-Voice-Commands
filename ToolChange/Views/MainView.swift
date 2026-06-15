/*
See the LICENSE.txt file for this sample's licensing information.

Abstract:
The app's main view.
*/

import SwiftUI

struct MainView: View {
    /// The environment value to get the `OpenImmersiveSpaceAction` instance.
    @Environment(AppModel.self) private var appModel
    @Environment(\.openImmersiveSpace) var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) var dismissImmersiveSpace

    var body: some View {
        VStack() {
            Text("Tool Changing Example")
                .font(.title)
                .padding()
            
            SpeechContentView()
            
            HStack() {
                Button("Open Tool") {
                    Task {
                        if appModel.immersiveSpaceState == .closed {
                            await openImmersiveSpace(id: "ToolTrackingScene")
                        }
                    }
                }
                .padding()
                .disabled(appModel.immersiveSpaceState != .closed)
                
                Button("Close") {
                    Task {
                        if appModel.immersiveSpaceState == .open {
                            await dismissImmersiveSpace()
                        }
                    }
                }
                .padding()
                .disabled(appModel.immersiveSpaceState != .open)
            }
            .padding()
            
            // Show bone group controls when immersive space is open
            if appModel.immersiveSpaceState == .open {
                    ToolControlView()
                        .environment(appModel)
                        .padding()
                        .transition(.scale.combined(with: .opacity))
                
            }
        }
//        .frame(minWidth: 800, minHeight: 600)
        .animation(.easeInOut, value: appModel.immersiveSpaceState)
    }
}

#Preview(windowStyle: .automatic) {
    MainView()
        .environment(AppModel())
}
