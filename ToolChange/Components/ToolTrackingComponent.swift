//
//  ToolTrackingComponent.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 17/11/25.
//

import RealityKit
import ARKit

/// A component that marks an entity for tool tracking (hand-based)
struct ToolTrackingComponent: Component, Codable {
    /// The chirality (left or right) of the hand to track
    var chirality: HandAnchor.Chirality
    
    /// The currently active tool entity attached to this hand
    var toolEntity: Entity?
    
    /// The name of the currently active tool
    var activeTool: String?
    
    /// Available tools that can be attached
    static let availableTools = [
        "Forceps_Bend_HP",
        "Forceps_Straight_HP",
        "Drill",
        "Scalpel",
        "Scissor_Suture"
    ]
    
    /// The drill ball entity (only used when drill is selected)
    var drillBall: ModelEntity?
    
    init(chirality: HandAnchor.Chirality) {
        self.chirality = chirality
        self.toolEntity = nil
        self.activeTool = nil
        self.drillBall = nil
    }
    
    enum CodingKeys: String, CodingKey {
        case chirality
        case activeTool
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        let chiralityValue = try container.decode(Int.self, forKey: .chirality)
        self.chirality = chiralityValue == 0 ? .left : .right
        self.activeTool = try container.decodeIfPresent(String.self, forKey: .activeTool)
        self.toolEntity = nil
        self.drillBall = nil
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(chirality == .left ? 0 : 1, forKey: .chirality)
        try container.encode(activeTool, forKey: .activeTool)
    }
}
