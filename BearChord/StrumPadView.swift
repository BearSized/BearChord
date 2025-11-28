//
//  StrumPadView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct StrumPadView: View {
    let notes: [Note]
    let onStrum: (Note) -> Void
    let onPress: (Note) -> Void
    let onRelease: (Note) -> Void
    
    @State private var activeNoteIndex: Int?

    var body: some View {
        GeometryReader { geometry in
            let stringHeight = geometry.size.height / CGFloat(notes.count)
            
            ZStack {
                // Visual Layer
                VStack(spacing: 0) {
                    ForEach(Array(notes.enumerated()), id: \.element.midiNote) { index, note in
                        ZStack {
                            Rectangle()
                                .fill(Color.white.opacity(0.05))
                                .border(Color.white.opacity(0.1), width: 0.5)
                            
                            // String Line
                            Rectangle()
                                .fill(Color.white.opacity(0.5))
                                .frame(height: 2)
                        }
                        .frame(height: stringHeight)
                    }
                }
                
                // Touch Layer
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let y = value.location.y
                                let index = Int(y / stringHeight)
                                
                                if index >= 0 && index < notes.count {
                                    if index != activeNoteIndex {
                                        // Release old if exists
                                        if let oldIndex = activeNoteIndex {
                                            onRelease(notes[oldIndex])
                                        }
                                        
                                        // Press new
                                        activeNoteIndex = index
                                        let note = notes[index]
                                        onPress(note)
                                        // onStrum(note) // REMOVED: Causes double-trigger and auto-cutoff
                                    }
                                } else {
                                    // Moved out of bounds
                                    if let oldIndex = activeNoteIndex {
                                        onRelease(notes[oldIndex])
                                        activeNoteIndex = nil
                                    }
                                }
                            }
                            .onEnded { _ in
                                if let oldIndex = activeNoteIndex {
                                    onRelease(notes[oldIndex])
                                    activeNoteIndex = nil
                                }
                            }
                    )
            }
        }
    }
}

struct StrumPadContainer: View {
    let chord: [Note]
    let onStrum: (Note) -> Void
    let onPress: (Note) -> Void
    let onRelease: (Note) -> Void
    
    var body: some View {
        StrumPadView(notes: chord, onStrum: onStrum, onPress: onPress, onRelease: onRelease)
    }
}
