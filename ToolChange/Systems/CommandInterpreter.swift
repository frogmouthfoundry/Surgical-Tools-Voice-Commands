////
////  CommandInterpreter.swift
////  HandModel
////
////  Created by Gabriel Elijah Lipkowitz gel on 17/11/25.
////
//
//import Foundation
//import FoundationModels
//
//@MainActor
//class CommandInterpreter {
//    
//    private var session: LanguageModelSession?
//    private let model = SystemLanguageModel.default
//    
//    // Reference to AppModel to check which space is open
//    weak var appModel: AppModel?
//    
//    // Define the possible actions as a Generable struct
//    @Generable
//    struct CommandAction {
//        @Guide(description: "The action to perform. For tools: 'openTools', 'closeTools', 'selectBentForceps', 'selectStraightForceps', 'selectDrill'', 'selectScalpel', 'selectScissors', 'clearTool', 'drillSpeed100', 'drillSpeed200', 'drillSpeed400', 'drillSpeed800', 'drillSpeed1200'. Or 'none' if no action matches")
//        let action: String
//        
//        @Guide(description: "Confidence level from 0.0 to 1.0")
//        let confidence: Double
//        
//        @Guide(description: "Brief explanation of why this action was chosen")
//        let reasoning: String
//    }
//    
//    init() {
//        setupSession()
//    }
//    
//    private func setupSession() {
//        guard model.isAvailable else {
//            print("âš ï¸ Foundation Model is not available on this device")
//            return
//        }
//        
//        let instructions = """
//        You are an intelligent voice command interpreter for a visionOS medical training app.
//        
//        Available actions:
//        - openTools: Open the surgical tools space (triggered by: "open tools", "activate tools", "show instruments", "start tool mode")
//        - closeTools: Close the surgical tools space (triggered by: "close tools", "dismiss tools", "exit tool mode")
//        - selectBentForceps: Select bent forceps (triggered by: "bent forceps", "curved forceps", "forceps bend")
//        - selectStraightForceps: Select straight forceps (triggered by: "straight forceps", "forceps straight")
//        - selectDrill: Select drill (triggered by: "drill")
//        - selectScalpel: Select scalpel (triggered by: "scalpel", "knife", "blade")
//        - selectScissors: Select suture scissors (triggered by: "scissors", "suture scissors", "cutting scissors")
//        - clearTool: Clear current tool selection (triggered by: "clear tool", "remove tool", "no tool", "empty hand")
//        - drillSpeed100: Set drill speed to 100 RPM (triggered by: "100 RPM", "one hundred RPM", "speed 100", "set to 100")
//        - drillSpeed200: Set drill speed to 200 RPM (triggered by: "200 RPM", "two hundred RPM", "speed 200", "set to 200")
//        - drillSpeed400: Set drill speed to 400 RPM (triggered by: "400 RPM", "four hundred RPM", "speed 400", "set to 400")
//        - drillSpeed800: Set drill speed to 800 RPM (triggered by: "800 RPM", "eight hundred RPM", "speed 800", "set to 800")
//        - drillSpeed1200: Set drill speed to 1200 RPM (triggered by: "1200 RPM", "twelve hundred RPM", "speed 1200", "set to 1200", "max speed", "maximum speed")
//        - none: No matching action found
//        
//        IMPORTANT CONTEXT AWARENESS:
//        - Users might say "open" without context - there is only one immersive space, open that
//        
//        Analyze the user's speech and determine which action best matches their intent.
//        Be flexible with natural language - users might say things like "can you give me the scalpel" or "I want to see the metacarpals". The registered command may be different due to accents too, so register close match such as "street" for "straight" or "high" and "height" for "hide". 
//        Return high confidence (0.8-1.0) for clear matches, medium (0.5-0.7) for probable matches, and low (0.0-0.4) for uncertain matches.
//        If confidence is below 0.5, set action to 'none'.
//        """
//        
//        session = LanguageModelSession(instructions: instructions)
//    }
//    
//    /// Interpret speech input and return the appropriate action
//    func interpretCommand(_ spokenText: String) async -> CommandAction? {
//        guard let session = session else {
//            print("âš ï¸ Language model session not available")
//            return nil
//        }
//        
//        // Add context about which mode is active
//        var contextInfo = ""
//        if let appModel = appModel {
//            if appModel.openImmersiveID == "HandTrackingScene" {
//                contextInfo = "\n\nCurrent mode: Bone Anatomy (bone commands should be prioritized)"
//            } else if appModel.openImmersiveID == "ToolTrackingScene" {
//                contextInfo = "\n\nCurrent mode: Surgical Tools (tool commands should be prioritized)"
//            }
//        }
//        
//        let prompt = """
//        User said: "\(spokenText)"\(contextInfo)
//        
//        What action should be performed?
//        """
//        
//        do {
//            let response = try await session.respond(
//                to: prompt,
//                generating: CommandAction.self
//            )
//            
//            let action = response.content
//            print("ðŸ¤– AI Interpretation:")
//            print("   Input: \(spokenText)")
//            print("   Action: \(action.action)")
//            print("   Confidence: \(action.confidence)")
//            print("   Reasoning: \(action.reasoning)")
//            
//            return action
//            
//        } catch {
//            print("âŒ Error interpreting command: \(error.localizedDescription)")
//            return nil
//        }
//    }
//}

//
//  CommandInterpreter.swift
//  HandModel
//
//  Updated to support continuous drill speed (0-1200 RPM) with relative adjustments
//

import Foundation
import FoundationModels

@MainActor
class CommandInterpreter {
    
    private var session: LanguageModelSession?
    private let model = SystemLanguageModel.default
    
    // Reference to AppModel to check which space is open
    weak var appModel: AppModel?
    
    // Define the possible actions as a Generable struct
    @Generable
    struct CommandAction {
        @Guide(description: """
            The action to perform. Options:
            - Tool commands: 'openTools', 'closeTools', 'selectBentForceps', 'selectStraightForceps', 'selectDrill', 'selectScalpel', 'selectScissors', 'clearTool'
            - Absolute speed: 'setSpeed:XXX' where XXX is RPM between 0-1200 (e.g., 'setSpeed:500')
            - Relative speed: 'increaseSpeed:XXX' or 'decreaseSpeed:XXX' where XXX is the amount (e.g., 'increaseSpeed:50')
            - Ambiguous increases: 'increaseSpeed' (no number) defaults to +50 RPM
            - Ambiguous decreases: 'decreaseSpeed' (no number) defaults to -50 RPM
            - Or 'none' if no action matches
            """)
        let action: String
        
        @Guide(description: "Confidence level from 0.0 to 1.0")
        let confidence: Double
        
        @Guide(description: "Brief explanation of why this action was chosen")
        let reasoning: String
    }
    
    init() {
        setupSession()
    }
    
    private func setupSession() {
        guard model.isAvailable else {
            print("⚠️ Foundation Model is not available on this device")
            return
        }
        
        let instructions = """
        You are an intelligent voice command interpreter for a visionOS medical training app.
        
        Available actions:
        - openTools: Open surgical tools space (triggered by: "open tools", "activate tools")
        - closeTools: Close surgical tools space (triggered by: "close tools", "dismiss tools")
        - selectBentForceps: Select bent forceps (triggered by: "bent forceps", "curved forceps")
        - selectStraightForceps: Select straight forceps (triggered by: "straight forceps")
        - selectDrill: Select drill
        - selectScalpel: Select scalpel
        - selectScissors: Select suture scissors
        - clearTool: Clear tool selection
        
        DRILL SPEED COMMANDS (0-1200 RPM):
        - setSpeed:XXX: Set to specific RPM (e.g., "setSpeed:500" for "set to 500 RPM", "500 RPM", "change speed to 800")
        - increaseSpeed:XXX: Increase by amount (e.g., "increaseSpeed:100" for "increase by 100 RPM", "go up 100")
        - increaseSpeed: Increase by default 50 RPM (for ambiguous: "increase speed", "faster", "speed up", "go faster")
        - decreaseSpeed:XXX: Decrease by amount (e.g., "decreaseSpeed:100" for "decrease by 100 RPM", "down 100")
        - decreaseSpeed: Decrease by default 50 RPM (for ambiguous: "decrease speed", "slower", "slow down")
        
        IMPORTANT RULES:
        - For specific RPM values: use setSpeed:XXX format
        - For "increase by X": use increaseSpeed:X
        - For "decrease by X": use decreaseSpeed:X
        - For just "faster"/"slower" without numbers: use increaseSpeed or decreaseSpeed (no colon)
        - Accept variations: "a bit faster" → increaseSpeed, "much faster" → increaseSpeed:100
        - Handle accents: "street" for "straight", "tree hundred" for "300"
        
        Return high confidence (0.8-1.0) for clear matches, medium (0.5-0.7) for probable, low (0.0-0.4) for uncertain.
        If confidence is below 0.5, set action to 'none'.
        """
        
        session = LanguageModelSession(instructions: instructions)
    }
    
    /// Interpret speech input and return the appropriate action
    func interpretCommand(_ spokenText: String) async -> CommandAction? {
        guard let session = session else {
            print("⚠️ Language model session not available")
            return nil
        }
        
        // Add context about current mode and current drill speed
        var contextInfo = ""
        if let appModel = appModel {
            if appModel.openImmersiveID == "ToolTrackingScene" {
                let currentSpeed = ToolTrackingSystem.drillSpeed
                contextInfo = "\n\nCurrent mode: Surgical Tools\nCurrent drill speed: \(currentSpeed) RPM"
            }
        }
        
        let prompt = """
        User said: "\(spokenText)"\(contextInfo)
        
        What action should be performed?
        """
        
        do {
            let response = try await session.respond(
                to: prompt,
                generating: CommandAction.self
            )
            
            let action = response.content
            print("🤖 AI Interpretation:")
            print("   Input: \(spokenText)")
            print("   Action: \(action.action)")
            print("   Confidence: \(action.confidence)")
            print("   Reasoning: \(action.reasoning)")
            
            return action
            
        } catch {
            print("❌ Error interpreting command: \(error.localizedDescription)")
            return nil
        }
    }
}
