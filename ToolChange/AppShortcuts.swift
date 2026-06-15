////
////  AppShortcuts.swift
////  HandModel
////
////  Define Siri phrases and shortcuts
////
//
//import AppIntents
//
//struct ToolChangeShortcuts: AppShortcutsProvider {
//    static var appShortcuts: [AppShortcut] {
//        AppShortcut(
//            intent: SelectToolIntent(),
//            phrases: [
//                "Select \(.applicationName) tool",
//                "Choose \(.applicationName) tool",
//                "Switch to \(.applicationName) tool",
//                "Use \(.applicationName) tool"
//            ],
//            shortTitle: "Select Tool",
//            systemImageName: "wrench.and.screwdriver"
//        )
//        
//        AppShortcut(
//            intent: ClearToolIntent(),
//            phrases: [
//                "Clear \(.applicationName) tool",
//                "Remove \(.applicationName) tool",
//                "No tool in \(.applicationName)"
//            ],
//            shortTitle: "Clear Tool",
//            systemImageName: "xmark.circle"
//        )
//        
//        AppShortcut(
//            intent: SetDrillSpeedIntent(),
//            phrases: [
//                "Set drill speed to \(\.$rpm) in \(.applicationName)",
//                "Change drill to \(\.$rpm) in \(.applicationName)",
//                "Drill at \(\.$rpm) in \(.applicationName)"
//            ],
//            shortTitle: "Set Speed",
//            systemImageName: "speedometer"
//        )
//        
//        AppShortcut(
//            intent: IncreaseDrillSpeedIntent(),
//            phrases: [
//                "Increase drill speed in \(.applicationName)",
//                "Speed up drill in \(.applicationName)",
//                "Faster in \(.applicationName)"
//            ],
//            shortTitle: "Speed Up",
//            systemImageName: "plus.circle"
//        )
//        
//        AppShortcut(
//            intent: DecreaseDrillSpeedIntent(),
//            phrases: [
//                "Decrease drill speed in \(.applicationName)",
//                "Slow down drill in \(.applicationName)",
//                "Slower in \(.applicationName)"
//            ],
//            shortTitle: "Slow Down",
//            systemImageName: "minus.circle"
//        )
//    }
//}
