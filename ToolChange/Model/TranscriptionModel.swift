//
//  TranscriptionModel.swift
//  TestTranscription
//
//  Created by Matteo Altobello on 03/08/25.
//


// MARK: - Model
import Foundation

struct TranscriptionModel {
    var finalizedText: String = ""
    var currentText: String = ""
    var isRecording: Bool = false
    
    var displayText: String {
        let finalized = finalizedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if finalized.isEmpty && current.isEmpty {
            return ""
        } else if finalized.isEmpty {
            return current
        } else if current.isEmpty {
            return finalized
        } else {
            return finalized + "\n" + current
        }
    }
}
