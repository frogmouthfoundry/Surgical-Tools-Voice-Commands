//
//  HapticFeedbackManager.swift
//  HandModel
//
//  Manages haptic feedback for Logitech Muse spatial stylus
//  Based on Apple's spatial accessory haptics pattern
//

import Foundation
import GameController
import CoreHaptics

/// Manages haptic feedback for Logitech Muse spatial stylus
@MainActor @Observable
final class HapticFeedbackManager {
    static let shared = HapticFeedbackManager()
    
    // MARK: - Properties
    
    private var connectedController: GCController?
    private var hapticEngine: CHHapticEngine?
    
    // Pre-created haptic patterns for different feedback types
    private var successPattern: CHHapticPattern?
    private var errorPattern: CHHapticPattern?
    private var notificationPattern: CHHapticPattern?
    
    // Haptic players for each pattern
    private var successPlayer: CHHapticPatternPlayer?
    private var errorPlayer: CHHapticPatternPlayer?
    private var notificationPlayer: CHHapticPatternPlayer?
    
    // MARK: - Initialization
    
    init() {
        setupControllerObservers()
        checkForConnectedControllers()
    }
    
    // MARK: - Controller Detection
    
    private func setupControllerObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(controllerConnected(_:)),
            name: .GCControllerDidConnect,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(controllerDisconnected(_:)),
            name: .GCControllerDidDisconnect,
            object: nil
        )
    }
    
    private func checkForConnectedControllers() {
        // Check if Logitech Muse or any spatial stylus is already connected
        for controller in GCController.controllers() {
            print("🔍 Found controller: \(controller.vendorName ?? "Unknown")")
            print("   Product: \(controller.productCategory)")
            
            // Accept controllers with haptics (spatial accessories have haptics)
            if controller.haptics != nil {
                setupController(controller)
                break
            }
        }
    }
    
    @objc private func controllerConnected(_ notification: Notification) {
        guard let controller = notification.object as? GCController else { return }
        
        print("🔌 Controller connected: \(controller.vendorName ?? "Unknown")")
        print("   Product: \(controller.productCategory)")
        
        // Accept controllers with haptics
        if controller.haptics != nil {
            setupController(controller)
        }
    }
    
    @objc private func controllerDisconnected(_ notification: Notification) {
        guard let controller = notification.object as? GCController else { return }
        
        if controller == connectedController {
            print("❌ Controller disconnected: \(controller.vendorName ?? "Unknown")")
            connectedController = nil
            hapticEngine = nil
            successPlayer = nil
            errorPlayer = nil
            notificationPlayer = nil
        }
    }
    
    // MARK: - Setup Haptics (Apple Pattern)
    
    private func setupController(_ controller: GCController) {
        guard let haptics = controller.haptics else {
            print("⚠️ Controller has no haptics support")
            return
        }
        
        connectedController = controller
        print("✅ Controller setup: \(controller.vendorName ?? "Unknown")")
        print("   Haptics: Available")
        if let battery = controller.battery {
            print("   Battery: \(battery.batteryLevel)")
        }
        
        // Create haptic engine using Apple's pattern
        setupHapticsEngine(haptics: haptics)
        
        // Create all haptic patterns
        createHapticPatterns()
    }
    
    /// Setup haptics engine (following Apple's HapticsModel pattern)
    private func setupHapticsEngine(haptics: GCDeviceHaptics) {
        if hapticEngine == nil {
            // Create engine with default locality (Apple's pattern)
            hapticEngine = haptics.createEngine(withLocality: .default)
            
            do {
                try hapticEngine?.start()
                print("✅ Haptic engine started")
            } catch {
                print("⚠️ Failed to start haptic engine: \(error)")
            }
        }
    }
    
    /// Create all haptic patterns and players
    private func createHapticPatterns() {
        guard let engine = hapticEngine else { return }
        
        // SUCCESS PATTERN: Single sharp tap
        do {
            successPattern = try CHHapticPattern(events: [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
                    ],
                    relativeTime: 0.0
                )
            ], parameters: [])
            
            if let pattern = successPattern {
                successPlayer = try engine.makePlayer(with: pattern)
            }
        } catch {
            print("⚠️ Failed to create success pattern: \(error)")
        }
        
        // ERROR PATTERN: Three quick pulses
        do {
            errorPattern = try CHHapticPattern(events: [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6)
                    ],
                    relativeTime: 0.0
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6)
                    ],
                    relativeTime: 0.06
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6)
                    ],
                    relativeTime: 0.12
                )
            ], parameters: [])
            
            if let pattern = errorPattern {
                errorPlayer = try engine.makePlayer(with: pattern)
            }
        } catch {
            print("⚠️ Failed to create error pattern: \(error)")
        }
        
        // NOTIFICATION PATTERN: Soft, brief vibration
        do {
            notificationPattern = try CHHapticPattern(events: [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4)
                    ],
                    relativeTime: 0.0
                )
            ], parameters: [])
            
            if let pattern = notificationPattern {
                notificationPlayer = try engine.makePlayer(with: pattern)
            }
        } catch {
            print("⚠️ Failed to create notification pattern: \(error)")
        }
    }
    
    // MARK: - Public Haptic API
    
    /// Check if a controller is connected with haptics
    var isControllerConnected: Bool {
        return connectedController != nil && hapticEngine != nil
    }
    
    /// Play success haptic (tool selection confirmed)
    func playSuccess() {
        guard isControllerConnected else {
            return
        }
        
        do {
            try successPlayer?.start(atTime: CHHapticTimeImmediate)
            print("🎮 Success haptic played")
        } catch {
            print("⚠️ Failed to play success haptic: \(error)")
        }
    }
    
    /// Play error haptic (command rejected)
    func playError() {
        guard isControllerConnected else {
            return
        }
        
        do {
            try errorPlayer?.start(atTime: CHHapticTimeImmediate)
            print("🎮 Error haptic played")
        } catch {
            print("⚠️ Failed to play error haptic: \(error)")
        }
    }
    
    /// Play notification haptic (palm detected, state change)
    func playNotification() {
        guard isControllerConnected else {
            return
        }
        
        do {
            try notificationPlayer?.start(atTime: CHHapticTimeImmediate)
            print("🎮 Notification haptic played")
        } catch {
            print("⚠️ Failed to play notification haptic: \(error)")
        }
    }
    
    /// Play double tap haptic (strong confirmation)
    func playDoubleTap() {
        guard isControllerConnected else {
            return
        }
        
        // Play success haptic twice with delay
        do {
            try successPlayer?.start(atTime: CHHapticTimeImmediate)
            
            // Schedule second tap
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
                try? self.successPlayer?.start(atTime: CHHapticTimeImmediate)
            }
            
            print("🎮 Double tap haptic played")
        } catch {
            print("⚠️ Failed to play double tap haptic: \(error)")
        }
    }
    
    // MARK: - Cleanup
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        Task { @MainActor in
            try? self.hapticEngine?.stop()
        }
    }
}

// MARK: - Convenience Extensions

extension HapticFeedbackManager {
    /// Setup convenience method (can be called from your view setup)
    func setup() {
        // Already setup in init, but can be called explicitly if needed
        checkForConnectedControllers()
    }
}
