//
//  ToolTrackingSystem.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 17/11/25.
//

import SwiftUI
import RealityKit
import ARKit

/// A system that provides tool-tracking capabilities for hands (index finger fallback).
struct ToolTrackingSystem: System {
    /// The active ARKit session.
    static var arSession = ARKitSession()
    
    /// The provider instance for hand-tracking.
    static let handTracking = HandTrackingProvider()
    
    /// The most recent anchor that the provider detects on the left hand.
    static var latestLeftHand: HandAnchor?
    
    /// The most recent anchor that the provider detects on the right hand.
    static var latestRightHand: HandAnchor?
    
    /// Cache for loaded tool models
    static var toolModelCache: [String: Entity] = [:]
    
    /// Cache for tool scale factors (to apply after cloning)
    static var toolScaleCache: [String: Float] = [:]
    
    /// Currently selected tool name
    static var selectedTool: String? {
        didSet {
            print("🔧 ToolTrackingSystem.selectedTool changed to: \(selectedTool ?? "nil")")
        }
    }
    
    /// Current drill speed in RPM
    static var drillSpeed: Int = 400 {
        didSet {
            print("⚙️ ToolTrackingSystem.drillSpeed changed to: \(drillSpeed) RPM")
        }
    }
    
    /// Flag to track if session has been started
    static var sessionStarted = false
    
    /// Track if right palm is facing up (for gesture-gated voice commands)
    static var isRightPalmUp = false {
        didSet {
            if isRightPalmUp != oldValue {
                // Notify about palm state change
                NotificationCenter.default.post(
                    name: NSNotification.Name("PalmOrientationChanged"),
                    object: nil,
                    userInfo: ["isRightPalmUp": isRightPalmUp]
                )
            }
        }
    }
    
    /// Threshold angle in radians for "palm up" detection (within 45 degrees of vertical)
    static let palmUpThreshold: Float = .pi / 4 * 3  // 135 degrees
    
    /// The query this system uses to find all entities with the tool-tracking component.
    static let query = EntityQuery(where: .has(ToolTrackingComponent.self))
    
    init(scene: RealityKit.Scene) {
        // Only start session and preload once
        if !Self.sessionStarted {
            Self.sessionStarted = true
            Task {
                await Self.preloadToolModels()
                await Self.runSession()
            }
        }
    }
    
    /// Preload all tool models into cache
    @MainActor
    static func preloadToolModels() async {
        let toolNames = ToolTrackingComponent.availableTools
        
        print("🔧 Starting to preload \(toolNames.count) tool models...")
        
        let targetLength: Float = 0.205  // 17.5cm target length
        
        for toolName in toolNames {
            do {
                let model = try await ModelEntity(named: toolName)
                
                // Try to get bounds from the model's mesh
                if let meshBounds = model.model?.mesh.bounds {
                    let modelSize = meshBounds.extents
                    
                    print("📏 Model \(toolName) dimensions:")
                    print("   X: \(modelSize.x)m, Y: \(modelSize.y)m, Z: \(modelSize.z)m")
                    
                    // Find the longest dimension (assuming that's the tool length)
                    let actualLength = max(modelSize.x, modelSize.y, modelSize.z)
                    
                    if actualLength > 0 {
                        // Calculate scale factor to achieve target length
                        let scaleFactor = targetLength / actualLength
                        
                        // Store scale factor to apply after cloning
                        toolScaleCache[toolName] = scaleFactor
                        
                        print("✅ Loaded tool: \(toolName)")
                        print("   Original length: \(actualLength * 100)cm → Target: \(targetLength * 100)cm (scale: \(scaleFactor))")
                    } else {
                        print("⚠️ Invalid bounds for \(toolName), using default scale 0.1")
                        toolScaleCache[toolName] = 0.1
                    }
                } else {
                    print("⚠️ No mesh bounds for \(toolName), using default scale 0.1")
                    toolScaleCache[toolName] = 0.1
                }
                
                // Store model WITHOUT scaling (scale will be applied after cloning)
                toolModelCache[toolName] = model
            } catch {
                print("⚠️ Could not load tool model: \(toolName) - \(error.localizedDescription)")
                // Create a simple procedural tool as fallback
                toolModelCache[toolName] = createProceduralTool(named: toolName)
                toolScaleCache[toolName] = 1.0  // Procedural tools already correct size
            }
        }
        
        print("🔧 Preloaded \(toolModelCache.count) tool models")
    }
    
    /// Check if the right palm is facing up based on hand skeleton
    static func checkRightPalmOrientation(handAnchor: HandAnchor) -> Bool {
        guard let handSkeleton = handAnchor.handSkeleton else { return false }
        
        // FIRST: Check if palm is facing up
        let isPalmFacingUp = checkPalmFacingUp(handAnchor: handAnchor, handSkeleton: handSkeleton)
        
        // SECOND: Check if hand is open (fingers extended)
        let isHandOpen = checkHandOpen(handSkeleton: handSkeleton)
        
        // BOTH conditions must be true
        let result = isPalmFacingUp && isHandOpen
        
        // Debug logging (uncomment for testing)
        // if Int.random(in: 0...60) == 0 {
        //     print("🖐️ Palm up: \(isPalmFacingUp), Hand open: \(isHandOpen), Result: \(result)")
        // }
        
        return result
    }
    
    /// Check if palm is facing upward (orientation only)
    private static func checkPalmFacingUp(handAnchor: HandAnchor, handSkeleton: HandSkeleton) -> Bool {
        
        // To get the palm normal, we need to use cross product of two vectors on the palm
        // We'll use: index finger knuckle, middle finger knuckle, and wrist
        
        let wristJoint = handSkeleton.joint(.wrist)
        let wristTransform = handAnchor.originFromAnchorTransform * wristJoint.anchorFromJointTransform
        
        let indexKnuckleJoint = handSkeleton.joint(.indexFingerKnuckle)
        let indexKnuckleTransform = handAnchor.originFromAnchorTransform * indexKnuckleJoint.anchorFromJointTransform
        
        let pinkyKnuckleJoint = handSkeleton.joint(.littleFingerKnuckle)
        let pinkyKnuckleTransform = handAnchor.originFromAnchorTransform * pinkyKnuckleJoint.anchorFromJointTransform
        
        // Extract positions
        let wristPos = SIMD3<Float>(
            wristTransform.columns.3.x,
            wristTransform.columns.3.y,
            wristTransform.columns.3.z
        )
        
        let indexKnucklePos = SIMD3<Float>(
            indexKnuckleTransform.columns.3.x,
            indexKnuckleTransform.columns.3.y,
            indexKnuckleTransform.columns.3.z
        )
        
        let pinkyKnucklePos = SIMD3<Float>(
            pinkyKnuckleTransform.columns.3.x,
            pinkyKnuckleTransform.columns.3.y,
            pinkyKnuckleTransform.columns.3.z
        )
        
        // Create two vectors on the palm plane
        let vector1 = indexKnucklePos - wristPos  // Wrist to index knuckle
        let vector2 = pinkyKnucklePos - wristPos  // Wrist to pinky knuckle
        
        // Cross product gives us the palm normal (perpendicular to palm surface)
        // For right hand: cross(vector1, vector2) points out of palm back
        // For palm up, this should point downward (negative Y)
        let palmNormal = normalize(cross(vector1, vector2))
        
        // World up vector
        let worldUp = SIMD3<Float>(0, 1, 0)
        
        // Calculate angle between palm normal and world up
        let dotProduct = dot(palmNormal, worldUp)
        
        // Palm is "up" if the normal points downward (opposite of world up)
        // This means dotProduct should be negative (pointing down)
        // We want dotProduct < -0.707 (which is approximately pointing more than 45° away from up)
        let isPalmUp = dotProduct > -cos(palmUpThreshold)
        
        return isPalmUp
    }
    
    /// Check if hand is open (fingers extended, not in a fist)
    private static func checkHandOpen(handSkeleton: HandSkeleton) -> Bool {
        // Check if fingers are extended by measuring distance from palm to fingertips
        // We'll check index, middle, ring, and pinky fingers
        
        // Get wrist position as reference
        let wristJoint = handSkeleton.joint(.wrist)
        let wristPos = wristJoint.anchorFromJointTransform.columns.3
        
        // Check each finger's extension
        let fingers: [(tip: HandSkeleton.JointName, knuckle: HandSkeleton.JointName)] = [
            (.indexFingerTip, .indexFingerKnuckle),
            (.middleFingerTip, .middleFingerKnuckle),
            (.ringFingerTip, .ringFingerKnuckle),
            (.littleFingerTip, .littleFingerKnuckle)
        ]
        
        var extendedFingers = 0
        
        for finger in fingers {
            let tipJoint = handSkeleton.joint(finger.tip)
            let knuckleJoint = handSkeleton.joint(finger.knuckle)
            
            let tipPos = tipJoint.anchorFromJointTransform.columns.3
            let knucklePos = knuckleJoint.anchorFromJointTransform.columns.3
            
            // Calculate distances
            let tipToWrist = distance(
                SIMD3<Float>(tipPos.x, tipPos.y, tipPos.z),
                SIMD3<Float>(wristPos.x, wristPos.y, wristPos.z)
            )
            
            let knuckleToWrist = distance(
                SIMD3<Float>(knucklePos.x, knucklePos.y, knucklePos.z),
                SIMD3<Float>(wristPos.x, wristPos.y, wristPos.z)
            )
            
            // Finger is extended if tip is significantly further from wrist than knuckle
            // Typically, extended finger has tip ~1.5-2x further than knuckle
            let extensionRatio = tipToWrist / knuckleToWrist
            
            if extensionRatio > 1.3 {  // Finger is reasonably extended
                extendedFingers += 1
            }
        }
        
        // Hand is "open" if at least 3 out of 4 fingers are extended
        // (allows for slight curl or one finger bent)
        let isOpen = extendedFingers >= 3
        
        return isOpen
    }
    
    /// Create a simple procedural tool as fallback
    static func createProceduralTool(named: String) -> Entity {
        let toolEntity = Entity()
        let toolLength: Float = 0.205  // 17.5cm
        let toolRadius: Float = 0.005
        
        let handleMesh = MeshResource.generateCylinder(height: toolLength, radius: toolRadius)
        let handleMaterial = SimpleMaterial(
            color: .init(red: 0.7, green: 0.3, blue: 0.3, alpha: 1.0),
            isMetallic: true
        )
        let handleEntity = ModelEntity(mesh: handleMesh, materials: [handleMaterial])
        
        // Tool extends along Z-axis (forward direction)
        // Position cylinder so it starts at origin and extends in +Z
        handleEntity.position = SIMD3<Float>(0, 0, toolLength / 2)
        // Cylinder by default is vertical (Y-axis), rotate 90° around X to align with Z
        handleEntity.orientation = simd_quatf(angle: .pi / 2, axis: SIMD3<Float>(1, 0, 0))
        
        toolEntity.addChild(handleEntity)
        
        // Add tip marker at the origin (finger tip)
        let tipMesh = MeshResource.generateSphere(radius: toolRadius * 3)
        let tipMaterial = SimpleMaterial(color: .systemYellow, isMetallic: false)
        let tipEntity = ModelEntity(mesh: tipMesh, materials: [tipMaterial])
        tipEntity.position = SIMD3<Float>(0, 0, 0)
        toolEntity.addChild(tipEntity)
        
        print("🔧 Created procedural tool: \(named) - 17.5cm long")
        
        return toolEntity
    }
    
    @MainActor
    static func runSession() async {
        do {
            try await arSession.run([handTracking])
            print("✅ Hand tracking session started for index finger fallback")
        } catch {
            print("❌ Hand tracking error: \(error.localizedDescription)")
        }
        
        for await anchorUpdate in handTracking.anchorUpdates {
            switch anchorUpdate.anchor.chirality {
            case .left:
                self.latestLeftHand = anchorUpdate.anchor
            case .right:
                self.latestRightHand = anchorUpdate.anchor
            }
        }
    }
    
    func update(context: SceneUpdateContext) {
        let toolEntities = context.entities(matching: Self.query, updatingSystemWhen: .rendering)
        
        // Check if stylus is connected - if so, disable hand tracking
        let stylusConnected = AccessoryStatusManager.shared.isConnected
        
        // Update right palm orientation status (ALWAYS check, regardless of stylus)
        // Palm detection is used for voice commands, not just tool rendering
        if let rightHand = Self.latestRightHand {
            Self.isRightPalmUp = Self.checkRightPalmOrientation(handAnchor: rightHand)
        } else {
            Self.isRightPalmUp = false
        }
        
        for entity in toolEntities {
            guard var toolComponent = entity.components[ToolTrackingComponent.self] else { continue }
            
            // PRIORITY: If stylus is connected, disable hand tracking tools
            if stylusConnected {
                // Remove hand tool if it exists
                if let handTool = toolComponent.toolEntity {
                    handTool.removeFromParent()
                    toolComponent.toolEntity = nil
                    toolComponent.activeTool = nil
                    entity.components.set(toolComponent)
                }
                continue  // Skip hand tracking when stylus is active
            }
            
            guard let handAnchor: HandAnchor = switch toolComponent.chirality {
            case .left: Self.latestLeftHand
            case .right: Self.latestRightHand
            } else { continue }
            
            // Check if we need to update the tool
            if toolComponent.activeTool != Self.selectedTool {
                print("🔄 Updating tool from '\(toolComponent.activeTool ?? "nil")' to '\(Self.selectedTool ?? "nil")'")
                
                // Remove old tool if exists
                if let oldTool = toolComponent.toolEntity {
                    oldTool.removeFromParent()
                    print("🗑️ Removed old tool")
                }
                
                // Remove old drill ball if exists
                if let oldDrillBall = toolComponent.drillBall {
                    oldDrillBall.removeFromParent()
                    toolComponent.drillBall = nil
                    print("🗑️ Removed old drill ball")
                }
                
                // Add new tool if one is selected
                if let selectedTool = Self.selectedTool,
                   let cachedModel = Self.toolModelCache[selectedTool] {
                    let newTool = cachedModel.clone(recursive: true)
                    
                    // Apply scale after cloning (critical!)
                    if let scaleFactor = Self.toolScaleCache[selectedTool] {
                        newTool.scale = SIMD3<Float>(repeating: scaleFactor)
                        print("🔧 Applied scale \(scaleFactor) to \(selectedTool)")
                    }
                    
                    entity.addChild(newTool)
                    toolComponent.toolEntity = newTool
                    toolComponent.activeTool = selectedTool
                    
                    // Add drill ball if drill is selected
                    if selectedTool == "Drill" {
                        let drillBall = DrillRotationComponent.createDrillBall(rpm: Self.drillSpeed)
                        
                        // Parent to entity (hand anchor) not tool, to avoid scale inheritance
                        entity.addChild(drillBall)
                        drillBall.position = [0, 0, 0] // At entity origin (finger tip)
                        toolComponent.drillBall = drillBall
                        print("🔵 Added rotating drill ball at \(Self.drillSpeed) RPM")
                    }
                    
                    entity.components.set(toolComponent)  // Save changes
                    print("✅ Index finger tool switched to: \(selectedTool)")
                } else {
                    toolComponent.toolEntity = nil
                    toolComponent.activeTool = nil
                    entity.components.set(toolComponent)  // Save changes
                    print("🔧 No tool selected")
                }
            }
            
            // Position the tool at index finger tip with index finger orientation
            if let toolEntity = toolComponent.toolEntity,
               let handSkeleton = handAnchor.handSkeleton {
                
                // Get index finger tip position
                let indexTipJoint = handSkeleton.joint(.indexFingerTip)
                let indexTipTransform = handAnchor.originFromAnchorTransform * indexTipJoint.anchorFromJointTransform
                
                // Get index finger intermediate joint for orientation
                let indexIntermediateJoint = handSkeleton.joint(.indexFingerIntermediateBase)
                let indexIntermediateTransform = handAnchor.originFromAnchorTransform * indexIntermediateJoint.anchorFromJointTransform
                
                // Extract positions
                let tipPos = SIMD3<Float>(
                    indexTipTransform.columns.3.x,
                    indexTipTransform.columns.3.y,
                    indexTipTransform.columns.3.z
                )
                
                let intermediatePos = SIMD3<Float>(
                    indexIntermediateTransform.columns.3.x,
                    indexIntermediateTransform.columns.3.y,
                    indexIntermediateTransform.columns.3.z
                )
                
                // Calculate finger direction (from intermediate to tip)
                let fingerDirection = normalize(tipPos - intermediatePos)
                
                // Create orientation aligned with finger direction
                let upVector = SIMD3<Float>(0, 1, 0)
                let rightVector = normalize(cross(fingerDirection, upVector))
                let correctedUp = normalize(cross(rightVector, fingerDirection))
                
                // Create rotation matrix where finger points along Z axis
                let rotationMatrix = float4x4(
                    SIMD4(rightVector.x, rightVector.y, rightVector.z, 0),
                    SIMD4(correctedUp.x, correctedUp.y, correctedUp.z, 0),
                    SIMD4(fingerDirection.x, fingerDirection.y, fingerDirection.z, 0),
                    SIMD4(0, 0, 0, 1)
                )
                
                // Apply position at finger tip and rotation aligned with finger
                toolEntity.position = tipPos
                toolEntity.orientation = simd_quatf(rotationMatrix)
                // Don't override scale - it was set when the tool was created
            }
        }
    }
}
