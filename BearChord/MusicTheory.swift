//
//  MusicTheory.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import Foundation

struct Note: Identifiable, Equatable, Hashable, Codable {
    let midiNote: Int
    let name: String
    
    var id: Int { midiNote }
    
    init(midiNote: Int) {
        self.midiNote = midiNote
        let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        let octave = (midiNote / 12) - 1
        let noteIndex = midiNote % 12
        self.name = "\(noteNames[noteIndex])\(octave)"
    }
}

enum NoteName: String, CaseIterable, Identifiable, Codable {
    case C, C_Sharp = "C#", D, D_Sharp = "D#", E, F, F_Sharp = "F#", G, G_Sharp = "G#", A, A_Sharp = "A#", B
    
    var id: String { self.rawValue }
    
    var index: Int {
        return NoteName.allCases.firstIndex(of: self) ?? 0
    }
}

enum ChordQuality: String, CaseIterable, Identifiable, Codable {
    case major = "Maj"
    case minor = "min"
    case major7 = "Maj7"
    case minor7 = "min7"
    case dominant7 = "7"
    case diminished = "dim"
    case augmented = "aug"
    case sus2 = "sus2"
    case sus4 = "sus4"
    
    var id: String { self.rawValue }
    
    var intervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .major7: return [0, 4, 7, 11]
        case .minor7: return [0, 3, 7, 10]
        case .dominant7: return [0, 4, 7, 10]
        case .diminished: return [0, 3, 6]
        case .augmented: return [0, 4, 8]
        case .sus2: return [0, 2, 7]
        case .sus4: return [0, 5, 7]
        }
    }
}

struct Chord: Identifiable, Equatable, Hashable, Codable {
    let root: NoteName
    let quality: ChordQuality
    
    var id: String { "\(root.rawValue)\(quality.rawValue)" }
    
    var name: String {
        return "\(root.rawValue) \(quality.rawValue)"
    }
    
    var notes: [Note] {
        let rootIndex = root.index
        // Default to octave 4 for root
        let octave = 4
        let midiNotes = quality.intervals.map { interval in
            return (octave + 1) * 12 + rootIndex + interval
        }
        return midiNotes.map { Note(midiNote: $0) }
    }
    
    var strumNotes: [Note] {
        let rootIndex = root.index
        let baseOctave = 3 // Start lower for strumming
        
        // Define a 7-note pattern based on quality
        // Pattern: Root, 5th, Root+8, 3rd+8, 5th+8, Root+16, 3rd+16 (or similar)
        // Let's try a wide voicing: R, 5, R, 3, 5, R, 3
        
        var intervals: [Int] = []
        
        switch quality {
        case .major:
            intervals = [0, 7, 12, 16, 19, 24, 28] // R, 5, R, 3, 5, R, 3
        case .minor:
            intervals = [0, 7, 12, 15, 19, 24, 27] // R, 5, R, b3, 5, R, b3
        case .major7:
            intervals = [0, 7, 11, 12, 16, 19, 23] // R, 5, 7, R, 3, 5, 7
        case .minor7:
            intervals = [0, 7, 10, 12, 15, 19, 22] // R, 5, b7, R, b3, 5, b7
        case .dominant7:
            intervals = [0, 7, 10, 12, 16, 19, 22] // R, 5, b7, R, 3, 5, b7
        case .diminished:
            intervals = [0, 6, 12, 15, 18, 24, 27] // R, b5, R, b3, b5, R, b3
        case .augmented:
            intervals = [0, 8, 12, 16, 20, 24, 28] // R, #5, R, 3, #5, R, 3
        case .sus2:
            intervals = [0, 7, 12, 14, 19, 24, 26] // R, 5, R, 2, 5, R, 2
        case .sus4:
            intervals = [0, 7, 12, 17, 19, 24, 29] // R, 5, R, 4, 5, R, 4
        }
        
        let midiNotes = intervals.map { interval in
            return (baseOctave + 1) * 12 + rootIndex + interval
        }
        
        return midiNotes.map { Note(midiNote: $0) }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(root)
        hasher.combine(quality)
    }
}

enum ScaleType: String, CaseIterable, Identifiable, Codable {
    case major = "Major"
    case minor = "Minor"
    case dorian = "Dorian"
    case mixolydian = "Mixolydian"
    case phrygian = "Phrygian"
    case lydian = "Lydian"
    case locrian = "Locrian"
    
    var id: String { self.rawValue }
}

struct Scale {
    let root: NoteName
    let type: ScaleType
    
    var diatonicChords: [Chord] {
        let intervals: [Int]
        let qualities: [ChordQuality]
        
        switch type {
        case .major:
            intervals = [0, 2, 4, 5, 7, 9, 11]
            qualities = [.major, .minor, .minor, .major, .major, .minor, .diminished]
        case .minor:
            intervals = [0, 2, 3, 5, 7, 8, 10]
            qualities = [.minor, .diminished, .major, .minor, .minor, .major, .major]
        case .dorian:
            intervals = [0, 2, 3, 5, 7, 9, 10]
            qualities = [.minor, .minor, .major, .major, .minor, .diminished, .major]
        case .mixolydian:
            intervals = [0, 2, 4, 5, 7, 9, 10]
            qualities = [.major, .minor, .diminished, .major, .minor, .minor, .major]
        case .phrygian:
            intervals = [0, 1, 3, 5, 7, 8, 10]
            qualities = [.minor, .major, .major, .minor, .diminished, .major, .minor]
        case .lydian:
            intervals = [0, 2, 4, 6, 7, 9, 11]
            qualities = [.major, .major, .minor, .diminished, .major, .minor, .minor]
        case .locrian:
            intervals = [0, 1, 3, 5, 6, 8, 10]
            qualities = [.diminished, .major, .minor, .minor, .major, .major, .minor]
        }
        
        var chords: [Chord] = []
        let rootIndex = root.index
        let allNotes = NoteName.allCases
        
        for (index, interval) in intervals.enumerated() {
            let noteIndex = (rootIndex + interval) % 12
            let note = allNotes[noteIndex]
            let quality = qualities[index]
            chords.append(Chord(root: note, quality: quality))
        }
        
        return chords
    }
}
