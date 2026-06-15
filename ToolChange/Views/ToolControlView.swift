//
//  ToolControlView.swift
//  HandModel
//
//  Created by Gabriel Elijah Lipkowitz gel on 17/11/25.
//

import SwiftUI
internal import Combine

struct ToolControlView: View {
    @State private var selectedTool: String?
    @State private var drillSpeed: Int = 400  // Added for drill speed
    private let accessoryStatus = AccessoryStatusManager.shared
    
    var body: some View {
        VStack(spacing: 16) {
            // Accessory status indicator
            HStack(spacing: 8) {
                Image(systemName: accessoryStatus.isConnected ? "pencil.tip" : "hand.raised")
                    .font(.system(size: 18))
                    .foregroundStyle(accessoryStatus.isConnected ? .blue : .orange)
                
                Text(accessoryStatus.isConnected ? "Logitech Muse Connected" : "Using Index Finger Fallback")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Circle()
                    .fill(accessoryStatus.isConnected ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(accessoryStatus.isConnected ? Color.blue.opacity(0.1) : Color.orange.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            Text("Surgical Tools")
                .font(.headline)
            
            HStack(spacing: 12) {
                ToolButton(
                    title: "Bent Forceps",
                    toolName: "Forceps_Bend_HP",
                    icon: "scissors",
                    selectedTool: $selectedTool
                )
                
                ToolButton(
                    title: "Straight Forceps",
                    toolName: "Forceps_Straight_HP",
                    icon: "scissors",
                    selectedTool: $selectedTool
                )
                
                ToolButton(
                    title: "Drill",
                    toolName: "Drill",
                    icon: "eyedropper",
                    selectedTool: $selectedTool
                )
                
                ToolButton(
                    title: "Scalpel",
                    toolName: "Scalpel",
                    icon: "bandage",
                    selectedTool: $selectedTool
                )
                
                ToolButton(
                    title: "Suture Scissors",
                    toolName: "Scissor_Suture",
                    icon: "scissors.badge.ellipsis",
                    selectedTool: $selectedTool
                )
            }
            
            // Drill speed control - only show when drill is selected
            if selectedTool == "Drill" {
                DrillSpeedControlView(selectedSpeed: $drillSpeed)
                    .transition(.scale.combined(with: .opacity))
            }
            
            // Clear selection button
            if selectedTool != nil {
                Button {
                    selectedTool = nil
                    ToolTrackingSystem.selectedTool = nil
                    print("🔧 Cleared tool selection")
                } label: {
                    HStack {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                        Text("Clear Selection")
                            .font(.body)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.borderless)
                .hoverEffect()
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .onAppear {
            // Sync with system on appear
            selectedTool = ToolTrackingSystem.selectedTool
        }
        .onReceive(Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()) { _ in
            // Poll for changes from voice commands or other sources
            if selectedTool != ToolTrackingSystem.selectedTool {
                selectedTool = ToolTrackingSystem.selectedTool
                print("🔄 UI synced with system selection: \(selectedTool ?? "nil")")
            }
            
            // Sync drill speed
            if drillSpeed != ToolTrackingSystem.drillSpeed {
                drillSpeed = ToolTrackingSystem.drillSpeed
                print("🔄 UI synced with drill speed: \(drillSpeed) RPM")
            }
        }
    }
}

struct ToolButton: View {
    let title: String
    let toolName: String
    let icon: String
    @Binding var selectedTool: String?
    
    private var isActive: Bool {
        selectedTool == toolName
    }
    
    var body: some View {
        Button {
            selectedTool = toolName
            ToolTrackingSystem.selectedTool = toolName
            print("🔧 Selected tool: \(toolName)")
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundStyle(isActive ? .blue : .primary)
                    .frame(height: 32)
                
                Text(title)
                    .font(.caption)
                    .foregroundStyle(isActive ? .primary : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                
                if isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.blue)
                } else {
                    Image(systemName: "circle")
                        .font(.system(size: 16))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(isActive ? Color.blue.opacity(0.15) : Color.gray.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.borderless)
        .hoverEffect()
    }
}

#Preview {
    ToolControlView()
}
