//
//  SpeechToTextViewModel.swift
//  TestTranscription
//
//  Created by Matteo Altobello on 03/08/25.
//

import Foundation
import Speech
import AVFoundation

@MainActor
@Observable
class SpeechToTextViewModel {
    private(set) var model = TranscriptionModel()
    private(set) var errorMessage: String?
    private(set) var isStartingRecording = false  // NEW: Loading state for recording initialization
    
    private let audioManager = AudioManager()
    private let transcriptionManager = TranscriptionManager()
    private let commandInterpreter = CommandInterpreter()
    
    // MARK: - Word Detection
    
    /// Callback triggered when a command is interpreted
    var onCommandInterpreted: ((String, Double, UUID) async -> Void)?
    
    /// Set the AppModel reference for context-aware interpretation
    func setAppModel(_ appModel: AppModel) {
        commandInterpreter.appModel = appModel
    }
    
    /// Check transcribed text using AI to interpret commands
    private func interpretTranscribedText(_ text: String) {
        // Only interpret if text is substantial enough (more than 0 words)
        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        guard words.count >= 1 else { return }
        
        Task {
            // Generate unique ID for this command
            let commandID = UUID()
            
            // Notify that processing has started (with empty action to trigger loading)
            await onCommandInterpreted?("", -1.0, commandID)
            
            guard let commandAction = await commandInterpreter.interpretCommand(text) else {
                // AI interpretation failed
                await onCommandInterpreted?("REJECTED", -3.0, commandID)
                return
            }
            
            // Only execute if confidence is reasonable
            guard commandAction.confidence >= 0.5 else {
                print("âš ï¸ Low confidence (\(commandAction.confidence)), ignoring command")
                await onCommandInterpreted?("REJECTED", -2.0, commandID)  // Signal low confidence rejection
                return
            }
            
            // Skip 'none' actions
            guard commandAction.action != "none" else {
                await onCommandInterpreted?("REJECTED", -3.0, commandID)  // Signal no matching command
                return
            }
            
            await onCommandInterpreted?(commandAction.action, commandAction.confidence, commandID)
        }
    }
    
    // MARK: - Recording Controls
    
    func toggleRecording() {
        if model.isRecording {
            Task { await stopRecording() }
        } else {
            isStartingRecording = true  // Show loading
            Task {
                await startRecording()
                isStartingRecording = false  // Hide loading
            }
        }
    }
    
    func clearTranscript() {
        model.finalizedText = ""
        model.currentText = ""
        errorMessage = nil
    }
    
    // MARK: - Private Methods
    
    private func startRecording() async {
        guard await requestPermissions() else {
            errorMessage = "Permissions not granted"
            isStartingRecording = false  // Clear loading on error
            return
        }
        
        do {
            try audioManager.setupAudioSession()
            
            try await transcriptionManager.startTranscription { [weak self] text, isFinal in
                Task { @MainActor in
                    guard let self = self else { return }
                    
                    if isFinal {
                        // Clear previous commands before interpreting new one
                        self.model.finalizedText = text
                        self.model.currentText = ""
                        
                        // Interpret the finalized text with AI
                        self.interpretTranscribedText(text)
                    } else {
                        self.model.currentText = text
                    }
                }
            }
            
            try audioManager.startAudioStream { [weak self] buffer in
                try? self?.transcriptionManager.processAudioBuffer(buffer)
            }
            
            model.isRecording = true
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            isStartingRecording = false  // Clear loading on error
        }
    }
    
    private func stopRecording() async {
        audioManager.stopAudioStream()
        await transcriptionManager.stopTranscription()
        model.isRecording = false
    }
    
    private func requestPermissions() async -> Bool {
        let speechPermission = await transcriptionManager.requestSpeechPermission()
        let micPermission = await audioManager.requestMicrophonePermission()
        return speechPermission && micPermission
    }
}
