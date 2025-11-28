//
//  BearChordDocumentData.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import Foundation

// Helper struct for Codable
// Moved to separate file to ensure non-isolated conformance
struct BearChordDocumentData: Codable, Sendable {
    var drumGrid: [[Bool]]
    var chiptuneGrid: [[Bool]]
    var bpm: Double
    var masterLoopLength: TimeInterval
    var channels: [Channel] = []
}
