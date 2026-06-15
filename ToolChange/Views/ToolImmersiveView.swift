//
//  ToolImmersiveView.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 17/11/25.
//

import SwiftUI
import RealityKit
import ARKit
import GameController
import CoreHaptics

struct ToolImmersiveView: View {
    @State private var stylusToolManager = StylusToolManager()
    @Environment(AppModel.self) private var appModel
    
    var body: some View {
        RealityView { content in
            // Hand mesh section
            let leftHandEntity = try! await ModelEntity(named: "LeftHand")
            let rightHandEntity = try! await ModelEntity(named: "RightHand")
            leftHandEntity.setTransformMatrix(Transform().matrix, relativeTo: nil)
            rightHandEntity.setTransformMatrix(Transform().matrix, relativeTo: nil)
            appModel.leftHandEntity = leftHandEntity
            appModel.rightHandEntity = rightHandEntity
            content.add(leftHandEntity)
            content.add(rightHandEntity)
            await appModel.handStart()
            
            // CRITICAL: Register the ToolTrackingSystem so it runs
            ToolTrackingSystem.registerSystem()
            
            // CRITICAL: Register the DrillRotationSystem for rotating drill balls
            DrillRotationSystem.registerSystem()
            
            // Create root entity for both hand and stylus tools
            let toolRoot = Entity()
            
            // Add tool tracking for right hand (index finger fallback)
            let rightToolEntity = Entity()
            rightToolEntity.name = "RightHandTool"
            rightToolEntity.components.set(ToolTrackingComponent(chirality: .right))
            toolRoot.addChild(rightToolEntity)
            
            // Add tool tracking for left hand (index finger fallback)
//            let leftToolEntity = Entity()
//            leftToolEntity.name = "LeftHandTool"
//            leftToolEntity.components.set(ToolTrackingComponent(chirality: .left))
//            toolRoot.addChild(leftToolEntity)
//            
            content.add(toolRoot)
            
            print("✅ Hand tracking entities created (will be disabled when Muse connects)")
            
            // Set up stylus tracking
            stylusToolManager.rootEntity = toolRoot
            await stylusToolManager.setupStylusTracking()
        }
        .task {
            // Enable accessory tracking for stylus (Logitech Muse)
            let configuration = SpatialTrackingSession.Configuration(tracking: [.accessory])
            let session = SpatialTrackingSession()
            await session.run(configuration)
            print("✅ Spatial tracking session started for accessories")
        }
        .upperLimbVisibility(.hidden)
        .onDisappear {
            appModel.handStop()
        }
    }
}

// MARK: - Stylus Tool Manager
@MainActor
final class StylusToolManager: @unchecked Sendable {
    var rootEntity: Entity?
    
    // Haptics model (following Apple's pattern)
    var hapticsModel = HapticsModel()
    
    // Store anchor entities for each stylus
    private var stylusAnchors: [ObjectIdentifier: AnchorEntity] = [:]
    
    // Store tool entities for each stylus
    private var stylusToolEntities: [ObjectIdentifier: Entity] = [:]
    
    // Store drill ball entities for each stylus
    private var stylusDrillBalls: [ObjectIdentifier: ModelEntity] = [:]
    
    // Currently active tool name for each stylus
    private var activeStylusTools: [ObjectIdentifier: String] = [:]
    
    // Store GCStylus references to access haptics
    private var connectedStyli: [ObjectIdentifier: GCStylus] = [:]
    
    // Tool dimensions for procedural representation
    private let toolLength: Float = 0.205
//    private let toolLength: Float = 0.225
    private let toolRadius: Float = 0.005
    
    // Timer to check for tool updates
    private var updateTimer: Timer?
    
    func setupStylusTracking() async {
        // Handle existing styli
        let styli = GCStylus.styli
        
        print("🖊️ Found \(styli.count) stylus devices")
        
        if styli.isEmpty {
            print("⚠️ No Logitech Muse detected - using index finger fallback")
        }
        
        for stylus in styli {
            print("🖊️ Stylus: \(stylus.vendorName ?? "Unknown") - Category: \(stylus.productCategory)")
            if stylus.productCategory == GCProductCategorySpatialStylus {
                try? await setupStylus(stylus: stylus)
            }
        }
        
        // Start polling for tool changes
        startToolUpdatePolling()
        
        // Listen for new stylus connections
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name.GCStylusDidConnect,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self,
                  let stylus = note.object as? GCStylus else { return }
            print("🖊️ Stylus connected: \(stylus.vendorName ?? "Unknown")")
            if stylus.productCategory == GCProductCategorySpatialStylus {
                Task { @MainActor in
                    try? await self.setupStylus(stylus: stylus)
                }
            }
        }
        
        // Listen for disconnections
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name.GCStylusDidDisconnect,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self,
                  let stylus = note.object as? GCStylus else { return }
            print("🖊️ Stylus disconnected: \(stylus.vendorName ?? "Unknown")")
            Task { @MainActor in
                self.removeStylusTracking(for: stylus)
            }
        }
    }
    
    private func startToolUpdatePolling() {
        // Poll every frame to check if tool selection changed
        updateTimer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                await self.updateAllStylusTools()
            }
        }
    }
    
    private func updateAllStylusTools() async {
        for (key, anchor) in stylusAnchors {
            let currentTool = activeStylusTools[key]
            let selectedTool = ToolTrackingSystem.selectedTool
            
            if currentTool != selectedTool {
                print("🔄 Updating stylus tool from '\(currentTool ?? "nil")' to '\(selectedTool ?? "nil")'")
                
                // Play haptic feedback when tool changes (following Apple's pattern)
                playToolChangeHaptic()
                
                // Remove old tool
                stylusToolEntities[key]?.removeFromParent()
                
                // Remove old drill ball
                stylusDrillBalls[key]?.removeFromParent()
                stylusDrillBalls.removeValue(forKey: key)
                
                // Create new tool
                let newTool = await createToolForStylus(key: key, anchor: anchor)
                anchor.addChild(newTool)
                stylusToolEntities[key] = newTool
            }
        }
    }
    
    private func setupStylus(stylus: GCStylus) async throws {
        guard let root = rootEntity else { return }
        
        let source = try await AnchoringComponent.AccessoryAnchoringSource(device: stylus)
        
        print("📍 Available locations for stylus: \(source.accessoryLocations)")
        
        // Use the "aim" location which represents the stylus tip
        guard let location = source.locationName(named: "aim") else {
            print("⚠️ No 'aim' location found for stylus")
            return
        }
        
        print("✅ Using 'aim' location for Logitech Muse")
        
        // Create anchor entity that will track the stylus aim point
        let anchor = AnchorEntity(
            .accessory(from: source, location: location),
            trackingMode: .predicted,
            physicsSimulation: .none
        )
        
        root.addChild(anchor)
        
        let key = ObjectIdentifier(stylus)
        stylusAnchors[key] = anchor
        connectedStyli[key] = stylus
        
        // Setup haptics for this stylus (following Apple's pattern)
        if let haptics = stylus.haptics {
            hapticsModel.setupHaptics(haptics: haptics)
            print("✅ Haptics initialized for Logitech Muse")
        } else {
            print("⚠️ No haptics available on this stylus")
        }
        
        // Create initial tool
        let tool = await createToolForStylus(key: key, anchor: anchor)
        anchor.addChild(tool)
        stylusToolEntities[key] = tool
        
        print("✅ Logitech Muse tracking initialized with tool")
    }
    
    private func removeStylusTracking(for stylus: GCStylus) {
        let key = ObjectIdentifier(stylus)
        
        stylusAnchors[key]?.removeFromParent()
        stylusAnchors.removeValue(forKey: key)
        stylusToolEntities.removeValue(forKey: key)
        stylusDrillBalls.removeValue(forKey: key)
        activeStylusTools.removeValue(forKey: key)
        connectedStyli.removeValue(forKey: key)
        
        print("🗑️ Removed stylus tracking")
    }
    
    private func createToolForStylus(key: ObjectIdentifier, anchor: AnchorEntity) async -> Entity {
        let toolRoot = Entity()
        
        // Try to get selected tool from ToolTrackingSystem
        if let selectedTool = ToolTrackingSystem.selectedTool,
           let cachedModel = ToolTrackingSystem.toolModelCache[selectedTool] {
            
            // Clone the cached model
            let toolModel = cachedModel.clone(recursive: true)
            
            // Apply scale first (before calculating offsets)
            if let scaleFactor = ToolTrackingSystem.toolScaleCache[selectedTool] {
                toolModel.scale = SIMD3<Float>(
                    scaleFactor * 1.1,  // X (width)
                    scaleFactor * 1.1,  // Y (height)
                                    scaleFactor
                )
                print("🔧 Applied scale \(scaleFactor) to stylus tool \(selectedTool)")
            } else {
                toolModel.scale = SIMD3<Float>(1.0, 1.0, 1.0)
            }
            
            // Calculate offset to align model tip with stylus tip
            // Try to find a ModelEntity in the hierarchy to get bounds
            var meshBounds: BoundingBox? = nil
            
            // Check if toolModel itself is a ModelEntity
            if let modelEntity = toolModel as? ModelEntity {
                meshBounds = modelEntity.model?.mesh.bounds
            } else {
                // Search children for ModelEntity
                for child in toolModel.children {
                    if let modelEntity = child as? ModelEntity,
                       let bounds = modelEntity.model?.mesh.bounds {
                        meshBounds = bounds
                        break
                    }
                }
            }
            
            if let bounds = meshBounds {
                let scaledExtents = bounds.extents * toolModel.scale.x
                let center = bounds.center * toolModel.scale.x
                
                // Assuming tool extends along +Z, the tip should be at minimum Z
                // Offset so that the front of the model (minimum Z) is at origin
                // Tool Position
                let tipOffset = SIMD3<Float>(
                    -center.x,
                    -center.y,
                     -center.z + scaledExtents.z / 2 - 0.05 // Move forward so tip is at origin
                )
                
                toolModel.position = tipOffset
                print("📍 Tool tip offset: \(tipOffset)")
            } else {
                // If no bounds found, assume model is already centered at tip
                toolModel.position = SIMD3<Float>(0, 0, 0)
                print("⚠️ No mesh bounds found, using zero offset")
            }
            
            toolModel.orientation = simd_quatf(angle: 0, axis: SIMD3<Float>(1, 0, 0))  // Identity
            
            toolRoot.addChild(toolModel)
            activeStylusTools[key] = selectedTool
            
            // Add drill ball if drill is selected
            if selectedTool == "Drill" {
                let drillBall = DrillRotationComponent.createDrillBall(rpm: ToolTrackingSystem.drillSpeed)
                
                // Parent to anchor (not tool model) to avoid scale inheritance
                anchor.addChild(drillBall)
                drillBall.position = [-0.005, 0.001, -0.04] // At anchor origin (stylus tip)
                stylusDrillBalls[key] = drillBall
                print("🔵 Added rotating drill ball to stylus at \(ToolTrackingSystem.drillSpeed) RPM")
            }
            
            print("✅ Loaded stylus tool model: \(selectedTool) at aim location")
            
        } else {
            // Fallback: Create procedural tool
            let proceduralTool = createProceduralTool()
            toolRoot.addChild(proceduralTool)
            activeStylusTools[key] = nil
            
            print("🔧 Using procedural tool for stylus (no selection)")
        }
        
        // Axis indicator removed for cleaner visualization
        
        return toolRoot
    }
    
    private func createProceduralTool() -> Entity {
        let toolEntity = Entity()
        
        // Create tool handle (cylinder)
        let handleMesh = MeshResource.generateCylinder(
            height: toolLength,
            radius: toolRadius
        )
        
        let handleMaterial = SimpleMaterial(
            color: .init(red: 0.4, green: 0.4, blue: 0.4, alpha: 1.0),
            isMetallic: true
        )
        
        let handleEntity = ModelEntity(
            mesh: handleMesh,
            materials: [handleMaterial]
        )
        
        // Tool extends along Z-axis (forward from stylus tip)
        // Position cylinder so it starts at origin and extends in +Z
        handleEntity.position = SIMD3<Float>(0, 0, toolLength / 2)
        // Cylinder by default is vertical (Y-axis), rotate 90° around X to align with Z
        handleEntity.orientation = simd_quatf(angle: .pi / 2, axis: SIMD3<Float>(1, 0, 0))
        
        toolEntity.addChild(handleEntity)
        
        // Add visible tip marker at origin (stylus tip)
        let tipRadius: Float = toolRadius * 3
        let tipMesh = MeshResource.generateSphere(radius: tipRadius)
        let tipMaterial = SimpleMaterial(color: .systemOrange, isMetallic: false)
        
        let tipEntity = ModelEntity(mesh: tipMesh, materials: [tipMaterial])
        tipEntity.position = .zero
        
        toolEntity.addChild(tipEntity)
        
        print("🔧 Created 17.5cm procedural tool for stylus")
        
        return toolEntity
    }
    
    private func createAxisIndicator() -> Entity {
        let length: Float = 0.03
        let thickness: Float = 0.002
        
        let axisRoot = Entity()
        
        // X axis (red)
        let xAxis = ModelEntity(
            mesh: .generateBox(size: SIMD3<Float>(length, thickness, thickness)),
            materials: [SimpleMaterial(color: .systemRed, isMetallic: false)]
        )
        xAxis.position = SIMD3<Float>(length / 2, 0, 0)
        
        // Y axis (green)
        let yAxis = ModelEntity(
            mesh: .generateBox(size: SIMD3<Float>(thickness, length, thickness)),
            materials: [SimpleMaterial(color: .systemGreen, isMetallic: false)]
        )
        yAxis.position = SIMD3<Float>(0, length / 2, 0)
        
        // Z axis (blue) - this is the direction the stylus points
        let zAxis = ModelEntity(
            mesh: .generateBox(size: SIMD3<Float>(thickness, thickness, length)),
            materials: [SimpleMaterial(color: .systemBlue, isMetallic: false)]
        )
        zAxis.position = SIMD3<Float>(0, 0, length / 2)
        
        axisRoot.addChild(xAxis)
        axisRoot.addChild(yAxis)
        axisRoot.addChild(zAxis)
        
        return axisRoot
    }
    
    // MARK: - Haptic Feedback
    
    /// Play haptic feedback when tool changes (following Apple's transient pattern)
    private func playToolChangeHaptic() {
        guard let engine = hapticsModel.hapticEngine else {
            print("⚠️ No haptic engine available")
            return
        }
        
        // Create a transient haptic event for tool change (sharp tap)
        do {
            let pattern = try CHHapticPattern(events: [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
                    ],
                    relativeTime: 0.0
                )
            ], parameters: [])
            
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            
            print("🎮 Tool change haptic played")
        } catch {
            print("⚠️ Failed to play tool change haptic: \(error)")
        }
    }
    
    deinit {
        updateTimer?.invalidate()
    }
}

#Preview {
    ToolImmersiveView()
}
