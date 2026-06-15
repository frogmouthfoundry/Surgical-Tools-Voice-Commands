////
////  ToolEntity.swift
////  ToolChange
////
////  Created by Gabriel Elijah Lipkowitz gel on 13/1/26.
////
//
//
////
////  SelectToolIntent.swift
////  HandModel
////
////  App Intent for selecting surgical tools via Siri
////
//
//import AppIntents
//import SwiftUI
//
//// MARK: - Tool Entity
//struct ToolEntity: AppEntity {
//    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Surgical Tool")
//    static var defaultQuery = ToolQuery()
//    
//    var id: String
//    var displayRepresentation: DisplayRepresentation {
//        DisplayRepresentation(title: "\(displayName)")
//    }
//    
//    var displayName: String
//    var toolName: String // Internal name used by system
//    
//    static let allTools: [ToolEntity] = [
//        ToolEntity(id: "bent_forceps", displayName: "Bent Forceps", toolName: "Forceps_Bend_HP"),
//        ToolEntity(id: "straight_forceps", displayName: "Straight Forceps", toolName: "Forceps_Straight_HP"),
//        ToolEntity(id: "drill", displayName: "Drill", toolName: "Drill"),
//        ToolEntity(id: "scalpel", displayName: "Scalpel", toolName: "Scalpel"),
//        ToolEntity(id: "scissors", displayName: "Suture Scissors", toolName: "Scissor_Suture")
//    ]
//}
//
//struct ToolQuery: EntityQuery {
//    func entities(for identifiers: [String]) async throws -> [ToolEntity] {
//        ToolEntity.allTools.filter { identifiers.contains($0.id) }
//    }
//    
//    func suggestedEntities() async throws -> [ToolEntity] {
//        ToolEntity.allTools
//    }
//}
//
////// MARK: - Select Tool Intent
////struct SelectToolIntent: AppIntent {
////    static var title: LocalizedStringResource = "Select Surgical Tool"
////    static var description = IntentDescription("Select a surgical tool for the procedure")
////    
////    @Parameter(title: "Tool")
////    var tool: ToolEntity
////    
////    static var parameterSummary: some ParameterSummary {
////        Summary("Select \(\.$tool)")
////    }
////    
////    @MainActor
////    func perform() async throws -> some IntentResult {
////        ToolTrackingSystem.selectedTool = tool.toolName
////        print("🎤 Siri: Selected tool \(tool.displayName)")
////        return .result(dialog: "Selected \(tool.displayName)")
////    }
////}
////
////// MARK: - Clear Tool Intent
////struct ClearToolIntent: AppIntent {
////    static var title: LocalizedStringResource = "Clear Tool Selection"
////    static var description = IntentDescription("Clear the currently selected surgical tool")
////    
////    static var parameterSummary: some ParameterSummary {
////        Summary("Clear tool selection")
////    }
////    
////    @MainActor
////    func perform() async throws -> some IntentResult {
////        ToolTrackingSystem.selectedTool = nil
////        print("🎤 Siri: Cleared tool selection")
////        return .result(dialog: "Tool selection cleared")
////    }
////}
//
//// MARK: - Select Tool Intent
//struct SelectToolIntent: AppIntent, ProvidesDialog {
//    var value: Never?
//    // Add ProvidesDialog
//    static var title: LocalizedStringResource = "Select Surgical Tool"
//    static var description = IntentDescription("Select a surgical tool for the procedure")
//    
//    @Parameter(title: "Tool")
//    var tool: ToolEntity
//    
//    static var parameterSummary: some ParameterSummary {
//        Summary("Select \(\.$tool)")
//    }
//    
//    @MainActor
//    func perform() async throws -> some IntentResult & ProvidesDialog { // Add & ProvidesDialog
//        ToolTrackingSystem.selectedTool = tool.toolName
//        print("🎤 Siri: Selected tool \(tool.displayName)")
//        return .result(dialog: "Selected \(tool.displayName)")
//    }
//}
//
//// MARK: - Clear Tool Intent
//struct ClearToolIntent: AppIntent, ProvidesDialog {
//    var value: Never?
//    // Add ProvidesDialog
//    static var title: LocalizedStringResource = "Clear Tool Selection"
//    static var description = IntentDescription("Clear the currently selected surgical tool")
//    
//    static var parameterSummary: some ParameterSummary {
//        Summary("Clear tool selection")
//    }
//    
//    @MainActor
//    func perform() async throws -> some IntentResult & ProvidesDialog { // Add & ProvidesDialog
//        ToolTrackingSystem.selectedTool = nil
//        print("🎤 Siri: Cleared tool selection")
//        return .result(dialog: "Tool selection cleared")
//    }
//}
