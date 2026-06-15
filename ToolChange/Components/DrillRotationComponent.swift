//
//  DrillRotation.swift
//  HandModel
//
//  All drill rotation functionality in one file
//

import RealityKit
import ARKit
import UIKit

// MARK: - Component
/// Component that marks an entity as having drill rotation
struct DrillRotationComponent: Component, Codable {
    var rpm: Int
    
    init(rpm: Int = 400) {
        self.rpm = rpm
    }
}

// MARK: - System
/// System that rotates drill balls based on RPM
class DrillRotationSystem: System {
    static let query = EntityQuery(where: .has(DrillRotationComponent.self))
    
    required init(scene: RealityKit.Scene) {}
    
    func update(context: SceneUpdateContext) {
        let entities = context.scene.performQuery(Self.query)
        
        for entity in entities {
            guard var component = entity.components[DrillRotationComponent.self] else { continue }
            
            // Sync with system setting if drill is selected
            if ToolTrackingSystem.selectedTool == "Drill" {
                component.rpm = ToolTrackingSystem.drillSpeed
                entity.components[DrillRotationComponent.self] = component
            }
            
            // Calculate rotation: (RPM / 60) * 360 degrees/sec * deltaTime
            let degreesPerSecond = Float(component.rpm) / 60.0 * 360.0
            let radiansPerFrame = degreesPerSecond * Float(context.deltaTime) * .pi / 180.0
            
            // Rotate around Z-axis (forward direction - along the drill)
            entity.transform.rotation *= simd_quatf(angle: radiansPerFrame, axis: [0, 0, 1])
        }
    }
}

// MARK: - Helper Functions
extension DrillRotationComponent {
    /// Creates a rotating ball entity for the drill tip
    static func createDrillBall(rpm: Int = 400) -> ModelEntity {
        // Create main sphere - 5mm radius
        let ballRadius: Float = 0.005
        let ballMesh = MeshResource.generateSphere(radius: ballRadius)
        
        // Try to load the Bur.png texture
        var material = PhysicallyBasedMaterial()
        
        do {
            // Load the texture from the asset catalog or bundle
            let textureResource = try TextureResource.load(named: "Bur")
            material.baseColor = PhysicallyBasedMaterial.BaseColor(texture: .init(textureResource))
            material.metallic = 1.0
            material.roughness = 0.3
            print("✅ Loaded Bur.png texture for drill ball")
        } catch {
            // Fallback to orange color if texture fails to load
            print("⚠️ Failed to load Bur.png texture: \(error.localizedDescription)")
            material.baseColor = .init(tint: .orange)
            material.metallic = 1.0
            material.roughness = 0.3
        }
        
        let ball = ModelEntity(mesh: ballMesh, materials: [material])
        
        // Add rotation component
        ball.components[DrillRotationComponent.self] = DrillRotationComponent(rpm: rpm)
        
        return ball
    }
}
