//
//  AppModel.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 16/10/25.
//

import SwiftUI
import ARKit
import RealityKit

/// Maintains app-wide state
@MainActor
@Observable
class AppModel {
    
    static let jointsMap: [String: HandSkeleton.JointName] = [
        "wrist": .wrist,
        "thumb_metacarpal": .thumbKnuckle,
        "thumb_phalanx_proximal": .thumbIntermediateBase,
        "thumb_phalanx_distal": .thumbIntermediateTip,
        //"thumb_tip": .thumbTip,
        "index_finger_metacarpal": .indexFingerMetacarpal,
        "index_finger_phalanx_proximal": .indexFingerKnuckle,
        "index_finger_phalanx_intermediate": .indexFingerIntermediateBase,
        "index_finger_phalanx_distal": .indexFingerIntermediateTip,
        //"index_finger_tip": .indexFingerTip,
        "middle_finger_metacarpal": .middleFingerMetacarpal,
        "middle_finger_phalanx_proximal": .middleFingerKnuckle,
        "middle_finger_phalanx_intermediate": .middleFingerIntermediateBase,
        "middle_finger_phalanx_distal": .middleFingerIntermediateTip,
        //"middle_finger_tip": .middleFingerTip,
        "ring_finger_metacarpal": .ringFingerMetacarpal,
        "ring_finger_phalanx_proximal": .ringFingerKnuckle,
        "ring_finger_phalanx_intermediate": .ringFingerIntermediateBase,
        "ring_finger_phalanx_distal": .ringFingerIntermediateTip,
        //"ring_finger_tip": .ringFingerTip,
        "pinky_finger_metacarpal": .littleFingerMetacarpal,
        "pinky_finger_phalanx_proximal": .littleFingerKnuckle,
        "pinky_finger_phalanx_intermediate": .littleFingerIntermediateBase,
        "pinky_finger_phalanx_distal": .littleFingerIntermediateTip,
        //"pinky_finger_tip": .littleFingerTip,
    ]
    
    //    private var bonjourSession: BonjourSession?
    private let arkitSession = ARKitSession()
    private var handTrackingProvider = HandTrackingProvider()
    private var task: Task<Void, Error>?
    var leftHandEntity = ModelEntity()
    var rightHandEntity = ModelEntity()
    
    func handStart() async {
        let result = await arkitSession.requestAuthorization(for: [.handTracking])
        guard result[.handTracking] == .allowed else {
            return
        }
        task = Task {
            try! await arkitSession.run([handTrackingProvider])
            for await anchorUpdated in handTrackingProvider.anchorUpdates {
                if (anchorUpdated.event == .added || anchorUpdated.event == .updated)
                    && anchorUpdated.anchor.isTracked
                {
                    // 更新左右手的骨骼，并且将骨骼的变换广播
                    let handAnchor = anchorUpdated.anchor
                    if handAnchor.chirality == .right {
                        let t0 = Transform(
                            AffineTransform3D(
                                rotation: Rotation3D(
                                    angle: Angle2D(radians: .pi / 2),
                                    axis: RotationAxis3D.y
                                )
                            )
                        )
                        rightHandEntity.setTransformMatrix(
                            handAnchor.originFromAnchorTransform,
                            relativeTo: nil
                        )
                        for (name, jointName) in AppModel.jointsMap {
                            if let index = rightHandEntity.jointNames.firstIndex(of: name) {
                                let joint = handAnchor.handSkeleton!.joint(jointName)
                                let matrix = joint.anchorFromJointTransform * t0.matrix
                                rightHandEntity.jointTransforms[index] = Transform(matrix: matrix)
                            }
                        }
                        let codableJointTransforms = rightHandEntity.jointTransforms.map {
                            CodableTransform(from: $0.matrix)
                        }
                        let codableSkeleton = CodableSkeleton(
                            chirality: .right,
                            worldTransform: CodableTransform(
                                from: handAnchor.originFromAnchorTransform
                            ),
                            jointTransforms: codableJointTransforms
                        )
                        let data = try! JSONEncoder().encode(codableSkeleton)
                    }
                    if handAnchor.chirality == .left {
                        let t0 = Transform(
                            AffineTransform3D(
                                rotation: Rotation3D(
                                    angle: Angle2D(radians: .pi),
                                    axis: RotationAxis3D(x: 1, y: 0, z: -1)
                                )
                            )
                        )
                        leftHandEntity.setTransformMatrix(
                            handAnchor.originFromAnchorTransform,
                            relativeTo: nil
                        )
                        for (name, jointName) in AppModel.jointsMap {
                            if let index = leftHandEntity.jointNames.firstIndex(of: name) {
                                let joint = handAnchor.handSkeleton!.joint(jointName)
                                let matrix = joint.anchorFromJointTransform * t0.matrix
                                leftHandEntity.jointTransforms[index] = Transform(matrix: matrix)
                            }
                        }
                        let codableJointTransforms = leftHandEntity.jointTransforms.map {
                            CodableTransform(from: $0.matrix)
                        }
                        let codableSkeleton = CodableSkeleton(
                            chirality: .left,
                            worldTransform: CodableTransform(
                                from: handAnchor.originFromAnchorTransform
                            ),
                            jointTransforms: codableJointTransforms
                        )
                        let data = try! JSONEncoder().encode(codableSkeleton)
                    }
                }
            }
        }
    }

    func handStop() {
        leftHandEntity.removeFromParent()
        task?.cancel()
        arkitSession.stop()
        handTrackingProvider = HandTrackingProvider()
    }

    
    // MARK: - Immersive Space IDs
    let immersiveSpaceID = "HandTrackingScene"
    let toolImmersiveSpaceID = "ToolTrackingScene"
    
    enum ImmersiveSpaceState {
        case closed
        case inTransition
        case open
    }
    var immersiveSpaceState = ImmersiveSpaceState.closed
    var toolImmersiveSpaceState = ImmersiveSpaceState.closed
    var openImmersiveID = ""
    
    // MARK: - Bone Groups
    enum BoneGroup {
        case metacarpals
        case proximalPhalanges
        case middlePhalanges
        case distalPhalanges
    }
    
    // Track which bone groups are visible
    var visibleBoneGroups: Set<BoneGroup> = [.metacarpals, .proximalPhalanges, .middlePhalanges, .distalPhalanges]
    
    // MARK: - Gesture Recognition
    
    /// Check if right palm is facing up (for gesture-gated voice commands)
    var isRightPalmUp: Bool {
        return true
    }
    
    // MARK: - Tool Management
    var selectedTool: String? {
        didSet {
            // Sync with ToolTrackingSystem
            ToolTrackingSystem.selectedTool = selectedTool
            if let tool = selectedTool {
                print("🔧 AppModel selected tool: \(tool)")
            } else {
                print("🔧 AppModel cleared tool selection")
            }
        }
    }
    
    func selectTool(_ toolName: String) {
        selectedTool = toolName
    }
    
    func clearToolSelection() {
        selectedTool = nil
    }
    
    var drillSpeed: Int {
        get { ToolTrackingSystem.drillSpeed }
        set {
            ToolTrackingSystem.drillSpeed = newValue
            print("⚙️ AppModel set drill speed to \(newValue) RPM")
        }
    }
    
    func setDrillSpeed(_ rpm: Int) {
        drillSpeed = rpm
    }
    
    // Store actions for later use
    private var openImmersiveAction: OpenImmersiveSpaceAction?
    private var dismissImmersiveAction: DismissImmersiveSpaceAction?
    private var openToolImmersiveAction: OpenImmersiveSpaceAction?
    private var dismissToolImmersiveAction: DismissImmersiveSpaceAction?
    
    // MARK: - Bone Group Methods
    
    func isBoneGroupVisible(_ group: BoneGroup) -> Bool {
        return visibleBoneGroups.contains(group)
    }
    
    func toggleBoneGroup(_ group: BoneGroup) {
        if visibleBoneGroups.contains(group) {
            visibleBoneGroups.remove(group)
        } else {
            visibleBoneGroups.insert(group)
        }
    }
    
    // MARK: - Voice Command Methods (Bone Anatomy)
    
    /// Call this to open bone anatomy immersive space via voice command
    func activate() async {
        guard let action = openImmersiveAction else {
            print("⚠️ OpenImmersiveSpaceAction not set")
            return
        }
        print("🎤 Voice command: Opening bone anatomy space")
        await openImmersive(using: action)
    }
    
    /// Close bone anatomy immersive space via voice command
    func deactivate() async {
        guard let action = dismissImmersiveAction else {
            print("⚠️ DismissImmersiveSpaceAction not set")
            return
        }
        print("🎤 Voice command: Closing bone anatomy space")
        await dismissImmersive(using: action)
    }
    
    // MARK: - Voice Command Methods (Tools)
    
    /// Open tool immersive space via voice command
    func activateTools() async {
        guard let action = openToolImmersiveAction else {
            print("⚠️ OpenToolImmersiveSpaceAction not set")
            return
        }
        print("🎤 Voice command: Opening tool space")
        await openToolImmersive(using: action)
    }
    
    /// Close tool immersive space via voice command
    func deactivateTools() async {
        guard let action = dismissToolImmersiveAction else {
            print("⚠️ DismissToolImmersiveSpaceAction not set")
            return
        }
        print("🎤 Voice command: Closing tool space")
        await dismissToolImmersive(using: action)
    }
    
    /// Store the OpenImmersiveSpaceAction for later use
    func setOpenImmersiveAction(_ action: OpenImmersiveSpaceAction) {
        self.openImmersiveAction = action
        print("✓ OpenImmersiveSpaceAction registered")
    }
    
    /// Store the DismissImmersiveSpaceAction for later use
    func setDismissImmersiveAction(_ action: DismissImmersiveSpaceAction) {
        self.dismissImmersiveAction = action
        print("✓ DismissImmersiveSpaceAction registered")
    }
    
    /// Store the OpenToolImmersiveSpaceAction for later use
    func setOpenToolImmersiveAction(_ action: OpenImmersiveSpaceAction) {
        self.openToolImmersiveAction = action
        print("✓ OpenToolImmersiveSpaceAction registered")
    }
    
    /// Store the DismissToolImmersiveSpaceAction for later use
    func setDismissToolImmersiveAction(_ action: DismissImmersiveSpaceAction) {
        self.dismissToolImmersiveAction = action
        print("✓ DismissToolImmersiveSpaceAction registered")
    }
    
    // MARK: - Immersive Space Management (Bone Anatomy)
    
    func openImmersive(using action: OpenImmersiveSpaceAction) async {
        guard immersiveSpaceState == .closed else { return }
        
        immersiveSpaceState = .inTransition
        switch await action(id: immersiveSpaceID) {
        case .opened:
            break
            
        case .userCancelled, .error:
            fallthrough
        @unknown default:
            immersiveSpaceState = .closed
        }
    }
    
    func dismissImmersive(using action: DismissImmersiveSpaceAction) async {
        guard immersiveSpaceState == .open else { return }
        
        immersiveSpaceState = .inTransition
        await action()
        immersiveSpaceState = .closed
    }
    
    // MARK: - Immersive Space Management (Tools)
    
    func openToolImmersive(using action: OpenImmersiveSpaceAction) async {
        guard toolImmersiveSpaceState == .closed else { return }
        
        toolImmersiveSpaceState = .inTransition
        switch await action(id: toolImmersiveSpaceID) {
        case .opened:
            break
        case .userCancelled, .error:
            fallthrough
        @unknown default:
            toolImmersiveSpaceState = .closed
        }
    }
    
    func dismissToolImmersive(using action: DismissImmersiveSpaceAction) async {
        guard toolImmersiveSpaceState == .open else { return }
        
        toolImmersiveSpaceState = .inTransition
        await action()
        toolImmersiveSpaceState = .closed
    }
}
