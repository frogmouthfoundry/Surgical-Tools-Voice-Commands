//
//  CodableTransform.swift
//  VisionHandDemo
//
//  Created by Nathan Mak on 2025/11/5.
//
import simd

struct CodableTransform: Codable {
    let matrix: [[Float]]

    init(from matrix: float4x4) {
        self.matrix = [
            [matrix.columns.0.x, matrix.columns.0.y, matrix.columns.0.z, matrix.columns.0.w],
            [matrix.columns.1.x, matrix.columns.1.y, matrix.columns.1.z, matrix.columns.1.w],
            [matrix.columns.2.x, matrix.columns.2.y, matrix.columns.2.z, matrix.columns.2.w],
            [matrix.columns.3.x, matrix.columns.3.y, matrix.columns.3.z, matrix.columns.3.w],
        ]
    }

    // 转换回 simd_float4x4
    func toFloat4x4() -> float4x4 {
        guard matrix.count == 4,
            matrix[0].count == 4,
            matrix[1].count == 4,
            matrix[2].count == 4,
            matrix[3].count == 4
        else {
            fatalError("矩阵格式不正确")
        }

        let column0 = simd_float4(matrix[0][0], matrix[0][1], matrix[0][2], matrix[0][3])
        let column1 = simd_float4(matrix[1][0], matrix[1][1], matrix[1][2], matrix[1][3])
        let column2 = simd_float4(matrix[2][0], matrix[2][1], matrix[2][2], matrix[2][3])
        let column3 = simd_float4(matrix[3][0], matrix[3][1], matrix[3][2], matrix[3][3])

        return float4x4(columns: (column0, column1, column2, column3))
    }
}
