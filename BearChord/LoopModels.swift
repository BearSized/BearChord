//
//  LoopModels.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/27/25.
//

import SwiftUI

struct LoopEvent: Identifiable, Codable, Equatable {
    let id: UUID
    let timestamp: TimeInterval // Relative to loop start
    let note: Int // MIDI Note
    let isNoteOn: Bool
    let isSustain: Bool // New flag for Drone/Sustain playback
    
    init(note: Int, isNoteOn: Bool, timestamp: TimeInterval, isSustain: Bool = false) {
        self.id = UUID()
        self.note = note
        self.isNoteOn = isNoteOn
        self.timestamp = timestamp
        self.isSustain = isSustain
    }
}

enum ChannelType: String, Codable {
    case instrument
    case audio
}

struct CodableColor: Codable, Sendable {
    var red: Double
    var green: Double
    var blue: Double
    var opacity: Double
    
    // Default init - Pure Data, Non-Isolated
    init(red: Double, green: Double, blue: Double, opacity: Double) {
        self.red = red; self.green = green; self.blue = blue; self.opacity = opacity
    }
    
    var swiftUIColor: Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }
}

// Extension for MainActor isolated conversion
extension CodableColor {
    @MainActor
    init(color: Color) {
        if let cgColor = UIColor(color).cgColor.components {
            if cgColor.count >= 3 {
                self.red = Double(cgColor[0])
                self.green = Double(cgColor[1])
                self.blue = Double(cgColor[2])
                self.opacity = cgColor.count > 3 ? Double(cgColor[3]) : 1.0
            } else {
                self.red = 0; self.green = 0; self.blue = 1; self.opacity = 1
            }
        } else {
            self.red = 0; self.green = 0; self.blue = 1; self.opacity = 1
        }
    }
}

struct Channel: Identifiable, Codable, Sendable {
    let id: UUID
    var name: String
    var codableColor: CodableColor // Store as simple data
    
    var color: Color { // Computed property for UI
        codableColor.swiftUIColor
    }
    
    var type: ChannelType = .instrument
    var audioURL: URL?
    
    var events: [LoopEvent] = []
    var loopLength: TimeInterval = 0.0
    var volume: Float = 1.0
    var isMuted: Bool = false
    var isRecording: Bool = false
    var isPlaying: Bool = false
    
    // For playback tracking
    var lastPlaybackTime: TimeInterval = 0.0
    
    @MainActor
    init(id: UUID = UUID(), name: String, color: Color = .blue, type: ChannelType = .instrument) {
        self.id = id
        self.name = name
        self.codableColor = CodableColor(color: color)
        self.type = type
    }
    
    // Custom Codable to map color -> codableColor
    enum CodingKeys: String, CodingKey {
        case id, name, codableColor, type, audioURL, events, loopLength, volume, isMuted, isRecording, isPlaying, lastPlaybackTime
    }
    
    // Default synthesized Codable should work now if we use codableColor!
    // But we need to handle the migration if we had old data?
    // User just started, so maybe no old data concern.
    // Let's stick to synthesized Codable if possible.
}
