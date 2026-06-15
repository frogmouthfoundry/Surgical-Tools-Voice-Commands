//
//  CodableSkeleton.swift
//  VisionHandDemo
//
//  Created by Nathan Mak on 2025/11/5.
//
import Foundation

struct CodableSkeleton: Codable {
    enum Chirality: Codable {
        case left
        case right
    }
    let chirality: Chirality
    let worldTransform: CodableTransform
    let jointTransforms: [CodableTransform]
}
