////
////  DrillSpeedIntent.swift
////  HandModel
////
////  App Intent for changing drill speed via Siri (continuous 0-1200 RPM)
////
//
//import AppIntents
//
//// MARK: - Set Drill Speed Intent (Absolute)
//struct SetDrillSpeedIntent: AppIntent {
//    static var title: LocalizedStringResource = "Set Drill Speed"
//    static var description = IntentDescription("Set the drill rotation speed to a specific RPM")
//    
//    @Parameter(title: "Speed (RPM)", default: 400, controlStyle: .field)
//    var rpm: Int
//    
//    static var parameterSummary: some ParameterSummary {
//        Summary("Set drill speed to \(\.$rpm) RPM")
//    }
//    
//    @MainActor
//    func perform() async throws -> some IntentResult {
//        // Clamp to valid range
//        let clampedRPM = max(0, min(1200, rpm))
//        ToolTrackingSystem.drillSpeed = clampedRPM
//        print("🎤 Siri: Set drill speed to \(clampedRPM) RPM")
//        return .result(dialog: "Drill speed set to \(clampedRPM) RPM")
//    }
//}
//
//// MARK: - Increase Drill Speed Intent
//struct IncreaseDrillSpeedIntent: AppIntent {
//    static var title: LocalizedStringResource = "Increase Drill Speed"
//    static var description = IntentDescription("Increase the drill speed by a specified amount or default increment")
//    
//    @Parameter(title: "Amount (RPM)", default: 50)
//    var amount: Int?
//    
//    static var parameterSummary: some ParameterSummary {
//        Summary("Increase drill speed") {
//            \.$amount
//        }
//    }
//    
//    @MainActor
//    func perform() async throws -> some IntentResult {
//        let increment = amount ?? 50
//        let currentSpeed = ToolTrackingSystem.drillSpeed
//        let newSpeed = min(1200, currentSpeed + increment)
//        ToolTrackingSystem.drillSpeed = newSpeed
//        
//        print("🎤 Siri: Increased drill speed by \(increment) RPM to \(newSpeed) RPM")
//        return .result(dialog: "Drill speed increased to \(newSpeed) RPM")
//    }
//}
//
//// MARK: - Decrease Drill Speed Intent
//struct DecreaseDrillSpeedIntent: AppIntent {
//    static var title: LocalizedStringResource = "Decrease Drill Speed"
//    static var description = IntentDescription("Decrease the drill speed by a specified amount or default decrement")
//    
//    @Parameter(title: "Amount (RPM)", default: 50)
//    var amount: Int?
//    
//    static var parameterSummary: some ParameterSummary {
//        Summary("Decrease drill speed") {
//            \.$amount
//        }
//    }
//    
//    @MainActor
//    func perform() async throws -> some IntentResult {
//        let decrement = amount ?? 50
//        let currentSpeed = ToolTrackingSystem.drillSpeed
//        let newSpeed = max(0, currentSpeed - decrement)
//        ToolTrackingSystem.drillSpeed = newSpeed
//        
//        print("🎤 Siri: Decreased drill speed by \(decrement) RPM to \(newSpeed) RPM")
//        return .result(dialog: "Drill speed decreased to \(newSpeed) RPM")
//    }
//}
