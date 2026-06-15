//
//  AccessoryStatusManager.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 20/11/25.
//


//
//  AccessoryStatusManager.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 17/11/25.
//

import SwiftUI
import GameController

/// Tracks the connection status of spatial accessories (like Logitech Muse)
@MainActor
@Observable
final class AccessoryStatusManager {
    /// Shared singleton instance
    static let shared = AccessoryStatusManager()
    
    /// Whether a spatial stylus is currently connected
    var isConnected: Bool = false
    
    /// Number of connected spatial styli
    var connectedCount: Int = 0
    
    private init() {
        // Check initial state
        updateConnectionStatus()
        
        // Listen for connections
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name.GCStylusDidConnect,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateConnectionStatus()
        }
        
        // Listen for disconnections
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name.GCStylusDidDisconnect,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateConnectionStatus()
        }
    }
    
    private func updateConnectionStatus() {
        let styli = GCStylus.styli.filter { $0.productCategory == GCProductCategorySpatialStylus }
        connectedCount = styli.count
        isConnected = connectedCount > 0
        print("🖊️ Accessory status: \(connectedCount) spatial styli connected")
    }
}