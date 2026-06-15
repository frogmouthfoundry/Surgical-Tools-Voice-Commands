//
//  DrillSpeedControlView.swift
//  HandModel
//
//  Created for drill speed control feature
//

import SwiftUI

////struct DrillSpeedControlView: View {
////    @Binding var selectedSpeed: Int
////    let availableSpeeds = [100, 200, 400, 800, 1200]
////    
////    var body: some View {
////        VStack(spacing: 12) {
////            Text("Drill Speed Control")
////                .font(.headline)
////            
////            HStack(spacing: 8) {
////                ForEach(availableSpeeds, id: \.self) { speed in
////                    DrillSpeedButton(
////                        speed: speed,
////                        isSelected: selectedSpeed == speed,
////                        action: {
////                            selectedSpeed = speed
////                            ToolTrackingSystem.drillSpeed = speed
////                            print("🔧 Drill speed set to \(speed) RPM")
////                        }
////                    )
////                }
////            }
////            
////            // Visual indicator of current speed
////            HStack(spacing: 4) {
////                Image(systemName: "speedometer")
////                    .font(.system(size: 16))
////                    .foregroundStyle(.blue)
////                Text("\(selectedSpeed) RPM")
////                    .font(.subheadline)
////                    .fontWeight(.semibold)
////                    .foregroundStyle(.primary)
////            }
////            .padding(.vertical, 6)
////            .padding(.horizontal, 12)
////            .background(Color.blue.opacity(0.15))
////            .clipShape(RoundedRectangle(cornerRadius: 8))
////        }
////        .padding()
////        .background(.ultraThinMaterial)
////        .clipShape(RoundedRectangle(cornerRadius: 16))
////    }
////}
////
////struct DrillSpeedButton: View {
////    let speed: Int
////    let isSelected: Bool
////    let action: () -> Void
////    
////    var body: some View {
////        Button(action: action) {
////            VStack(spacing: 4) {
////                Text("\(speed)")
////                    .font(.system(size: 18, weight: .bold))
////                    .foregroundStyle(isSelected ? .white : .primary)
////                
////                Text("RPM")
////                    .font(.system(size: 10))
////                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
////            }
////            .frame(maxWidth: .infinity, minHeight: 50)
////            .background(isSelected ? Color.blue : Color.gray.opacity(0.1))
////            .clipShape(RoundedRectangle(cornerRadius: 10))
////            .overlay(
////                RoundedRectangle(cornerRadius: 10)
////                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
////            )
////            .hoverEffect()
////        }
////        .buttonStyle(.borderless)
////    }
////}
//
//struct DrillSpeedControlView: View {
//    @Binding var selectedSpeed: Int
//    let minSpeed = 0
//    let maxSpeed = 1200
//    
//    var body: some View {
//        VStack(spacing: 16) {
//            Text("Drill Speed Control")
//                .font(.headline)
//            
//            VStack(spacing: 8) {
//                // SwiftUI Slider
//                Slider(
//                    value: Binding(
//                        get: { Double(selectedSpeed) },
//                        set: { newValue in
//                            let roundedValue = Int(newValue)
//                            selectedSpeed = roundedValue
//                            ToolTrackingSystem.drillSpeed = roundedValue
//                        }
//                    ),
//                    in: Double(minSpeed)...Double(maxSpeed),
//                    step: 10 // Optional: small steps for smoother feel
//                )
//                .tint(.blue)
//                
//                HStack {
//                    Text("\(minSpeed) RPM").font(.caption).foregroundStyle(.secondary)
//                    Spacer()
//                    Text("\(maxSpeed) RPM").font(.caption).foregroundStyle(.secondary)
//                }
//            }
//            
//            // Visual indicator and manual readout
//            HStack(spacing: 12) {
//                Image(systemName: "speedometer")
//                    .font(.system(size: 20))
//                    .foregroundStyle(.blue)
//                
//                Text("\(selectedSpeed)")
//                    .font(.system(size: 24, weight: .bold, design: .monospaced))
//                
//                Text("RPM")
//                    .font(.subheadline)
//                    .foregroundStyle(.secondary)
//            }
//            .padding(.vertical, 8)
//            .padding(.horizontal, 20)
//            .background(Color.blue.opacity(0.1))
//            .clipShape(RoundedRectangle(cornerRadius: 12))
//        }
//        .padding(20)
//        .frame(width: 300)
//        .background(.ultraThinMaterial)
//        .clipShape(RoundedRectangle(cornerRadius: 20))
//    }
//}

//
//  DrillSpeedControlView.swift
//  HandModel
//
//  Slider-based drill speed control (0-1200 RPM)
//

import SwiftUI

struct DrillSpeedControlView: View {
    @Binding var selectedSpeed: Int
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Drill Speed Control")
                .font(.headline)
            
            // Main speed display
            HStack(spacing: 8) {
                Image(systemName: "speedometer")
                    .font(.system(size: 24))
                    .foregroundStyle(.blue)
                
                Text("\(selectedSpeed)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                
                Text("RPM")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 20)
            .background(Color.blue.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // Slider
            VStack(spacing: 8) {
                Slider(value: Binding(
                    get: { Double(selectedSpeed) },
                    set: { newValue in
                        let rounded = Int(newValue / 10) * 10 // Snap to 10 RPM increments
                        selectedSpeed = rounded
                        ToolTrackingSystem.drillSpeed = rounded
                    }
                ), in: 0...1200, step: 10)
                .tint(.blue)
                
                // Min/Max labels
                HStack {
                    Text("0")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("1200")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 4)
            
            // Quick preset buttons
            HStack(spacing: 8) {
                ForEach([100, 400, 800, 1200], id: \.self) { preset in
                    Button {
                        withAnimation(.snappy) {
                            selectedSpeed = preset
                            ToolTrackingSystem.drillSpeed = preset
                        }
                    } label: {
                        Text("\(preset)")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundStyle(selectedSpeed == preset ? .white : .blue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selectedSpeed == preset ? Color.blue : Color.blue.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.borderless)
                    .hoverEffect()
                }
            }
            
            // Fine adjustment buttons
            HStack(spacing: 12) {
                // Decrease buttons
                Button {
                    adjustSpeed(by: -50)
                } label: {
                    Label("-50", systemImage: "minus.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.borderless)
                .hoverEffect()
                
                Button {
                    adjustSpeed(by: -10)
                } label: {
                    Label("-10", systemImage: "minus.circle")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.borderless)
                .hoverEffect()
                
                Spacer()
                
                // Reset to default
                Button {
                    withAnimation(.snappy) {
                        selectedSpeed = 400
                        ToolTrackingSystem.drillSpeed = 400
                    }
                } label: {
                    Text("Reset")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .hoverEffect()
                
                Spacer()
                
                // Increase buttons
                Button {
                    adjustSpeed(by: 10)
                } label: {
                    Label("+10", systemImage: "plus.circle")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
                .buttonStyle(.borderless)
                .hoverEffect()
                
                Button {
                    adjustSpeed(by: 50)
                } label: {
                    Label("+50", systemImage: "plus.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                .buttonStyle(.borderless)
                .hoverEffect()
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private func adjustSpeed(by amount: Int) {
        withAnimation(.snappy) {
            let newSpeed = max(0, min(1200, selectedSpeed + amount))
            selectedSpeed = newSpeed
            ToolTrackingSystem.drillSpeed = newSpeed
        }
    }
}

#Preview {
    DrillSpeedControlView(selectedSpeed: .constant(400))
        .padding()
}
