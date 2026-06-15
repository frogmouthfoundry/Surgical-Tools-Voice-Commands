//
//  ContentView.swift
//  CreatewithSwift_AdvancedTranscription
//
//  Created by Matteo Altobello on 05/08/25.
//

import SwiftUI
import AVFoundation

/// Audio feedback manager for reliable sound playback
class AudioFeedbackManager {
    static let shared = AudioFeedbackManager()
    
    private var successPlayer: AVAudioPlayer?
    private var errorPlayer: AVAudioPlayer?
    private var registeredPlayer: AVAudioPlayer?
    
    init() {
        setupAudioSession()
        preloadSounds()
    }
    
    private func setupAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.ambient, mode: .default)
            try audioSession.setActive(true)
        } catch {
            print("⚠️ Audio session setup failed: \(error)")
        }
    }
    
    private func preloadSounds() {
        // Generate simple beep sounds programmatically
        successPlayer = createBeepPlayer(frequency: 800, duration: 0.1)
        errorPlayer = createBeepPlayer(frequency: 400, duration: 0.15)
        registeredPlayer = createBeepPlayer(frequency: 600, duration: 0.1)
    }
    
    private func createBeepPlayer(frequency: Float, duration: Double) -> AVAudioPlayer? {
        let sampleRate = 44100.0
        let numberOfSamples = Int(sampleRate * duration)
        
        var samples = [Int16](repeating: 0, count: numberOfSamples)
        let amplitude: Float = 0.3  // 30% volume
        
        for i in 0..<numberOfSamples {
            let sample = sin(2.0 * Float.pi * frequency * Float(i) / Float(sampleRate))
            samples[i] = Int16(sample * amplitude * Float(Int16.max))
        }
        
        // Create WAV data
        let data = createWAVData(samples: samples, sampleRate: Int(sampleRate))
        
        do {
            let player = try AVAudioPlayer(data: data)
            player.prepareToPlay()
            return player
        } catch {
            print("⚠️ Failed to create audio player: \(error)")
            return nil
        }
    }
    
    private func createWAVData(samples: [Int16], sampleRate: Int) -> Data {
        var data = Data()
        
        // WAV header
        let numChannels: Int16 = 1
        let bitsPerSample: Int16 = 16
        let byteRate = sampleRate * Int(numChannels) * Int(bitsPerSample) / 8
        let blockAlign: Int16 = numChannels * bitsPerSample / 8
        let dataSize = samples.count * 2
        
        // RIFF header
        data.append("RIFF".data(using: .ascii)!)
        data.append(UInt32(36 + dataSize).littleEndianData)
        data.append("WAVE".data(using: .ascii)!)
        
        // fmt chunk
        data.append("fmt ".data(using: .ascii)!)
        data.append(UInt32(16).littleEndianData)
        data.append(UInt16(1).littleEndianData)  // PCM
        data.append(numChannels.littleEndianData)
        data.append(UInt32(sampleRate).littleEndianData)
        data.append(UInt32(byteRate).littleEndianData)
        data.append(blockAlign.littleEndianData)
        data.append(bitsPerSample.littleEndianData)
        
        // data chunk
        data.append("data".data(using: .ascii)!)
        data.append(UInt32(dataSize).littleEndianData)
        
        for sample in samples {
            data.append(sample.littleEndianData)
        }
        
        return data
    }
    
    func playSuccess() {
        successPlayer?.currentTime = 0
        successPlayer?.play()
        print("🔊 Playing success sound")
    }
    
    func playError() {
        errorPlayer?.currentTime = 0
        errorPlayer?.play()
        print("🔊 Playing error sound")
    }
    
    func playRegistered() {
        registeredPlayer?.currentTime = 0
        registeredPlayer?.play()
        print("🔊 Playing error sound")
    }
}

// Helper extensions for Data conversion
extension UInt32 {
    var littleEndianData: Data {
        var value = self.littleEndian
        return Data(bytes: &value, count: MemoryLayout<UInt32>.size)
    }
}

extension UInt16 {
    var littleEndianData: Data {
        var value = self.littleEndian
        return Data(bytes: &value, count: MemoryLayout<UInt16>.size)
    }
}

extension Int16 {
    var littleEndianData: Data {
        var value = self.littleEndian
        return Data(bytes: &value, count: MemoryLayout<Int16>.size)
    }
}

struct SpeechContentView: View {
    @State private var viewModel = SpeechToTextViewModel()
    @Environment(AppModel.self) private var appModel
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    
    @State private var lastCommandAction = ""
    @State private var lastCommandConfidence: Double = 0.0
    @State private var showCommandFeedback = false
    @State private var commandRejectionReason = ""
    @State private var isProcessingCommand = false
    @State private var currentCommandID: UUID? = nil  // Track which command is being processed
    @State private var showPalmGestureRequired = false  // Show feedback when palm is not up
    @State private var palmCheckTimer: Timer? = nil  // Timer to check palm orientation
    @State private var isPalmUp = true  // Local state that updates UI
    
    var body: some View {
        VStack(spacing: 20) {
            
            // Palm Gesture Indicator (only show when tool space is open)
            //            if appModel.toolImmersiveSpaceState == .open {
            //                HStack(spacing: 12) {
            //                    Image(systemName: isPalmUp ? "hand.raised.fill" : "hand.raised.slash.fill")
            //                        .foregroundColor(isPalmUp ? .green : .orange)
            //                        .font(.system(size: 20))
            //
            //                    VStack(alignment: .leading, spacing: 2) {
            //                        Text(isPalmUp ? "Palm Up - Ready for Commands" : "Palm Up Required")
            //                            .font(.caption)
            //                            .fontWeight(.semibold)
            //                        Text(isPalmUp ? "Voice commands are active" : "Hold your right palm facing up to enable voice commands")
            //                            .font(.caption2)
            //                            .foregroundColor(.secondary)
            //                    }
            //                }
            //                .padding(.horizontal, 12)
            //                .padding(.vertical, 8)
            //                .background(isPalmUp ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
            //                .cornerRadius(8)
            //            }
            
            // Command Feedback Banner
            if isProcessingCommand {
                HStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(0.8)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Processing Command...")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Text("AI is analyzing your speech")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
                .transition(.move(edge: .top).combined(with: .opacity))
            } else if showCommandFeedback {
                if commandRejectionReason.isEmpty {
                    // Success feedback
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 20))
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Command Recognized")
                                .font(.caption)
                                .fontWeight(.semibold)
                            Text("\(lastCommandAction) (\(Int(lastCommandConfidence * 100))% confident)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else {
                    // Rejection feedback
                    HStack(spacing: 12) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.orange)
                            .font(.system(size: 20))
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Command Not Recognized")
                                .font(.caption)
                                .fontWeight(.semibold)
                            Text(commandRejectionReason)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            
            // Record Button
            Button(action: {
                viewModel.toggleRecording()
            }) {
                VStack {
                    if viewModel.isStartingRecording {
                        // Loading animation while initializing
                        ProgressView()
                            .scaleEffect(1.5)
                            .frame(width: 60, height: 60)
                            .tint(.blue)
                    } else {
                        Image(systemName: viewModel.model.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(viewModel.model.isRecording ? .red : .blue)
                    }
                    
                    Text(viewModel.isStartingRecording ? "Initializing..." :
                            viewModel.model.isRecording ? "Stop Recording" : "Start Recording")
                    .font(.headline)
                    .foregroundColor(viewModel.isStartingRecording ? .blue :
                                        viewModel.model.isRecording ? .red : .blue)
                }
            }
            .disabled(viewModel.isStartingRecording)  // Disable button while loading
            .padding()
            
            // Status Indicator
            if viewModel.model.isRecording {
                HStack {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .scaleEffect(viewModel.model.isRecording ? 1.0 : 0.5)
                        .animation(.easeInOut(duration: 0.5).repeatForever(), value: viewModel.model.isRecording)
                    
                    Text("Listening with AI...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Transcript Display
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if !viewModel.model.displayText.isEmpty {
                        Text(viewModel.model.displayText)
                            .font(.body)
                            .padding()
                            .frame(width: 360, alignment: .center)
                            .multilineTextAlignment(.center)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(10)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Tap the microphone to start...")
                                .font(.body)
                                .foregroundColor(.secondary)
                            
                            Text("- Bone Anatomy Commands:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .fontWeight(.semibold)
                                .padding(.top, 4)
                            
                            Text("- Open the anatomy view")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text("- Show the metacarpals")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            
                            Text("Tool Commands:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .fontWeight(.semibold)
                                .padding(.top, 4)
                            
                            Text("- Open the tool space")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text("- Give me the scalpel")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text("- Select bent forceps")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: 200)
            
            
            // Error Message
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }
            
        }
        .padding()
        .navigationTitle("AI Voice Commands")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Clear") {
                    viewModel.clearTranscript()
                }
                .disabled(viewModel.model.displayText.isEmpty)
            }
        }
        .onAppear {
            setupCommandInterpretation()
            setupImmersiveSpaceActions()
            //            setupPalmOrientationListener()
        }
        .onDisappear {
            //            removePalmOrientationListener()
        }
    }
    
    // MARK: - Setup Methods
    
    private func setupCommandInterpretation() {
        // Set AppModel reference for context-aware interpretation
        viewModel.setAppModel(appModel)
        
        viewModel.onCommandInterpreted = { action, confidence, commandID in
            await self.handleInterpretedCommand(action, confidence: confidence, commandID: commandID)
        }
    }
    
    private func setupImmersiveSpaceActions() {
        appModel.setOpenImmersiveAction(openImmersiveSpace)
        appModel.setDismissImmersiveAction(dismissImmersiveSpace)
        appModel.setOpenToolImmersiveAction(openImmersiveSpace)
        appModel.setDismissToolImmersiveAction(dismissImmersiveSpace)
    }
    
    private func setupPalmOrientationListener() {
        // Listen for palm orientation changes via notification
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("PalmOrientationChanged"),
            object: nil,
            queue: .main
        ) { notification in
            if let isUp = notification.userInfo?["isRightPalmUp"] as? Bool {
                withAnimation {
                    self.isPalmUp = isUp
                }
                
                // Play audio feedback on state change
                if isUp {
                    // Palm detected - success sound
                    AudioFeedbackManager.shared.playSuccess()
                    HapticFeedbackManager.shared.playNotification()
                } else {
                    // Palm lost - warning sound
                    AudioFeedbackManager.shared.playError()
                    HapticFeedbackManager.shared.playNotification()
                }
            }
        }
        
        // Also poll regularly as backup (every 0.1 seconds)
        palmCheckTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            let currentState = appModel.isRightPalmUp
            if self.isPalmUp != currentState {
                withAnimation {
                    self.isPalmUp = currentState
                }
                
                // Play audio feedback on state change (from polling)
                if currentState {
                    AudioFeedbackManager.shared.playSuccess()
                    HapticFeedbackManager.shared.playNotification()
                } else {
                    AudioFeedbackManager.shared.playError()
                    HapticFeedbackManager.shared.playNotification()
                }
            }
        }
    }
    
    private func removePalmOrientationListener() {
        NotificationCenter.default.removeObserver(
            self,
            name: NSNotification.Name("PalmOrientationChanged"),
            object: nil
        )
        palmCheckTimer?.invalidate()
        palmCheckTimer = nil
    }
    
    private func handleInterpretedCommand(_ action: String, confidence: Double, commandID: UUID) async {
        // Check if this is the loading signal (empty action with -1.0 confidence)
        if action.isEmpty && confidence < 0 {
            // Store this as the current command being processed
            currentCommandID = commandID
            
            withAnimation {
                isProcessingCommand = true
                showCommandFeedback = false
                commandRejectionReason = ""
            }
            
            AudioFeedbackManager.shared.playRegistered()
            
            return
        }
        
        // IMPORTANT: Only process if this is the latest command
        guard currentCommandID == commandID else {
            print("â­ï¸ Ignoring outdated command (ID: \(commandID.uuidString.prefix(8)))")
            return
        }
        
        // Check if this is a rejection signal (special marker for rejected commands)
        if action == "REJECTED" {
            withAnimation {
                isProcessingCommand = false
                showCommandFeedback = true
                commandRejectionReason = confidence == -2.0 ? "Confidence too low" :
                confidence == -3.0 ? "No matching command" :
                "Unable to process"
            }
            
            // Hide feedback after 3 seconds
            Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                // Only hide if this is still the current command
                if currentCommandID == commandID {
                    withAnimation {
                        showCommandFeedback = false
                        commandRejectionReason = ""
                    }
                }
            }
            return
        }
        
        // GESTURE GATE: Check if tool space is open and palm gesture is required
        let isToolCommand = ["openTools", "closeTools", "selectBentForceps", "selectStraightForceps",
                             "selectDrill", "selectScalpel", "selectScissors", "clearTool"].contains(action)
                             || action.hasPrefix("setSpeed")
                             || action.hasPrefix("increaseSpeed")
                             || action.hasPrefix("decreaseSpeed")
        
        if appModel.toolImmersiveSpaceState == .open && isToolCommand && !isPalmUp {
            // Reject command due to palm not being up
            withAnimation {
                isProcessingCommand = false
                showCommandFeedback = true
                commandRejectionReason = "Right palm must be facing up"
            }
            
            // Play error sound for rejected command
            AudioFeedbackManager.shared.playError()
            
            // Play haptic feedback on stylus if connected
            HapticFeedbackManager.shared.playError()
            
            print("🖐️ Command blocked - right palm not facing up")
            
            // Hide feedback after 3 seconds
            Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                if currentCommandID == commandID {
                    withAnimation {
                        showCommandFeedback = false
                        commandRejectionReason = ""
                    }
                }
            }
            return
        }
        
        // Hide loading and show success feedback
        withAnimation {
            isProcessingCommand = false
            lastCommandAction = action
            lastCommandConfidence = confidence
            showCommandFeedback = true
            commandRejectionReason = ""
        }
        
        // Play success sound for accepted command
        AudioFeedbackManager.shared.playSuccess()
        
        // Execute the command
        switch action {
            // Bone anatomy commands
        case "openImmersive":
            await appModel.activate()
            
        case "closeImmersive":
            await appModel.deactivate()
            
        case "toggleMetacarpals":
            appModel.toggleBoneGroup(.metacarpals)
            
        case "toggleProximal":
            appModel.toggleBoneGroup(.proximalPhalanges)
            
        case "toggleMiddle":
            appModel.toggleBoneGroup(.middlePhalanges)
            
        case "toggleDistal":
            appModel.toggleBoneGroup(.distalPhalanges)
            
            // Tool commands - Play haptic on stylus for tool changes
        case "openTools":
            await appModel.activateTools()
            HapticFeedbackManager.shared.playNotification()
            
        case "closeTools":
            await appModel.deactivateTools()
            HapticFeedbackManager.shared.playNotification()
            
        case "selectBentForceps":
            appModel.selectTool("Forceps_Bend_HP")
            HapticFeedbackManager.shared.playSuccess()
            
        case "selectStraightForceps":
            appModel.selectTool("Forceps_Straight_HP")
            HapticFeedbackManager.shared.playSuccess()
            
        case "selectScalpel":
            appModel.selectTool("Scalpel")
            HapticFeedbackManager.shared.playSuccess()
            
        case "selectDrill":
            appModel.selectTool("Drill")
            HapticFeedbackManager.shared.playSuccess()
            
        case "selectScissors":
            appModel.selectTool("Scissor_Suture")
            HapticFeedbackManager.shared.playSuccess()
            
        case "clearTool":
            appModel.clearToolSelection()
            HapticFeedbackManager.shared.playNotification()
            
            // Drill Speed Commands
//        case "drillSpeed100":
//            ToolTrackingSystem.drillSpeed = 100
//            HapticFeedbackManager.shared.playSuccess()
//            
//        case "drillSpeed200":
//            ToolTrackingSystem.drillSpeed = 200
//            HapticFeedbackManager.shared.playSuccess()
//            
//        case "drillSpeed400":
//            ToolTrackingSystem.drillSpeed = 400
//            HapticFeedbackManager.shared.playSuccess()
//            
//        case "drillSpeed800":
//            ToolTrackingSystem.drillSpeed = 800
//            HapticFeedbackManager.shared.playSuccess()
//            
//        case "drillSpeed1200":
//            ToolTrackingSystem.drillSpeed = 1200
//            HapticFeedbackManager.shared.playSuccess()
            
        default:
            print("âš ï¸ Unknown action: \(action)")
            
            
            if action.hasPrefix("setSpeed:") {
                // Absolute speed: "setSpeed:500"
                if let speedStr = action.split(separator: ":").last,
                   let speed = Int(speedStr) {
                    let clampedSpeed = max(0, min(1200, speed))
                    ToolTrackingSystem.drillSpeed = clampedSpeed
                    HapticFeedbackManager.shared.playSuccess()
                    print("🎤 Set drill speed to \(clampedSpeed) RPM")
                }
                
            } else if action.hasPrefix("increaseSpeed") {
                // Relative increase
                var amount = 50 // Default increment
                
                if action.contains(":"),
                   let amountStr = action.split(separator: ":").last,
                   let parsedAmount = Int(amountStr) {
                    amount = parsedAmount
                }
                
                let currentSpeed = ToolTrackingSystem.drillSpeed
                let newSpeed = min(1200, currentSpeed + amount)
                ToolTrackingSystem.drillSpeed = newSpeed
                HapticFeedbackManager.shared.playSuccess()
                print("🎤 Increased drill speed by \(amount) RPM to \(newSpeed) RPM")
                
            } else if action.hasPrefix("decreaseSpeed") {
                // Relative decrease
                var amount = 50 // Default decrement
                
                if action.contains(":"),
                   let amountStr = action.split(separator: ":").last,
                   let parsedAmount = Int(amountStr) {
                    amount = parsedAmount
                }
                
                let currentSpeed = ToolTrackingSystem.drillSpeed
                let newSpeed = max(0, currentSpeed - amount)
                ToolTrackingSystem.drillSpeed = newSpeed
                HapticFeedbackManager.shared.playSuccess()
                print("🎤 Decreased drill speed by \(amount) RPM to \(newSpeed) RPM")
            }
        }
        
        // Hide feedback after 2 seconds
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            // Only hide if this is still the current command
            if currentCommandID == commandID {
                withAnimation {
                    showCommandFeedback = false
                }
            }
        }
    }
}

#Preview {
    SpeechContentView()
        .environment(AppModel())
}
