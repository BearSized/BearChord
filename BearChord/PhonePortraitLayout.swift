//
//  PhonePortraitLayout.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/28/25.
//

import SwiftUI

struct PhonePortraitLayout: View {
    @ObservedObject var viewModel: BearChordViewModel
    let geometry: GeometryProxy
    let isSmallScreen: Bool
    
    @State private var lastActiveIndex: Int? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("BearChord")
                    .font(.system(.headline, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                
                Spacer()
                
                Menu {
                    Button("New Song", action: {
                        viewModel.createNewProject()
                    })
                    
                    Button("My Songs", action: {
                        viewModel.isShowingProjectList = true
                    })
                    
                    Button("Save Now", action: {
                        viewModel.saveProject()
                    })
                } label: {
                    Text("File")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.blue)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            
            // 50/50 Split for Portrait Mode on Small Screens
            let isPortrait = geometry.size.height > geometry.size.width
            let footerHeight: CGFloat = (isSmallScreen && isPortrait) ? geometry.size.height * 0.5 : (isSmallScreen ? 180 : 240)
            let middleHeight = geometry.size.height - footerHeight
            
            VStack(spacing: 0) {
                // Row 2: Middle Section (Display & Controls)
                DisplayView(viewModel: viewModel)
                    .padding(isSmallScreen ? 8 : 16)
                    .frame(width: geometry.size.width, height: middleHeight)
                    .clipped()
                
                // Row 3: Footer Section (Transport, Keys & StrumPad)
                VStack(spacing: 0) {
                    Spacer() // Push controls to bottom
                    
                    // Transport Bar (Sections & Record)
                    TransportBarView(viewModel: viewModel)
                        .frame(height: 60)
                        .background(Color.gray.opacity(0.05))
                    
                    if isSmallScreen {
                        
                        // Small Screen: Complex Grid
                        // Top: 3x2 Chords (Left) + StrumPad (Right)
                        // Bottom: Chord 7 (Full Width)
                        
                        let spacing: CGFloat = 8
                        let totalRows: CGFloat = 3
                        let totalCols: CGFloat = 4 // 3 for chords, 1 for strum
                        
                        GeometryReader { geo in
                            let colWidth = (geo.size.width - (spacing * (totalCols + 1))) / totalCols
                            let rowHeight = (geo.size.height - (spacing * (totalRows + 1))) / totalRows
                            
                            ZStack(alignment: .topLeading) {
                                // Layer 1: Chords (Background)
                                HStack(spacing: spacing) {
                                    // Left Column: All Chords (Rows 1-3)
                                    VStack(spacing: spacing) {
                                        // Row 1: Chords 0-2
                                        HStack(spacing: spacing) {
                                            ForEach(0..<3) { col in
                                                if col < viewModel.currentChords.count {
                                                    let chord = viewModel.currentChords[col]
                                                    ChordButtonView(
                                                        chord: chord,
                                                        isSelected: viewModel.selectedChords.contains(where: { $0.root == chord.root }) || (!viewModel.isChordAutoPlay && viewModel.activeStrumChord.root == chord.root)
                                                    )
                                                    .frame(width: colWidth, height: rowHeight)
                                                }
                                            }
                                        }
                                        
                                        // Row 2: Chords 3-5
                                        HStack(spacing: spacing) {
                                            ForEach(3..<6) { index in
                                                if index < viewModel.currentChords.count {
                                                    let chord = viewModel.currentChords[index]
                                                    ChordButtonView(
                                                        chord: chord,
                                                        isSelected: viewModel.selectedChords.contains(where: { $0.root == chord.root }) || (!viewModel.isChordAutoPlay && viewModel.activeStrumChord.root == chord.root)
                                                    )
                                                    .frame(width: colWidth, height: rowHeight)
                                                }
                                            }
                                        }
                                        
                                        // Row 3: Chord 6 + Toggles
                                        HStack(spacing: spacing) {
                                            // Chord 6 (Col 1)
                                            if 6 < viewModel.currentChords.count {
                                                let chord = viewModel.currentChords[6]
                                                ChordButtonView(
                                                    chord: chord,
                                                    isSelected: viewModel.selectedChords.contains(where: { $0.root == chord.root }) || (!viewModel.isChordAutoPlay && viewModel.activeStrumChord.root == chord.root)
                                                )
                                                .frame(width: colWidth, height: rowHeight)
                                            }
                                            
                                            // Latch Toggle (Col 2)
                                            ToggleKeyView(
                                                icon: "lock.fill", // SF Symbol
                                                label: "LATCH",
                                                isActive: viewModel.isSustainMode,
                                                activeColor: .orange
                                            ) {
                                                viewModel.isSustainMode.toggle()
                                            }
                                            .frame(width: colWidth, height: rowHeight)
                                            
                                            // Auto Play Toggle (Col 3)
                                            ToggleKeyView(
                                                icon: "play.circle.fill", // SF Symbol
                                                label: "AUTO",
                                                isActive: viewModel.isChordAutoPlay,
                                                activeColor: .green
                                            ) {
                                                viewModel.isChordAutoPlay.toggle()
                                            }
                                            .frame(width: colWidth, height: rowHeight)
                                        }
                                    }
                                    .contentShape(Rectangle()) // Ensure hit testing works on spacing
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                let location = value.location
                                                let x = location.x
                                                let y = location.y
                                                
                                                // Thresholds
                                                let totalHeight = (rowHeight * 3) + (spacing * 2)
                                                
                                                var index: Int? = nil
                                                
                                                // Check Bounds (Local to VStack)
                                                if x >= 0 && y >= 0 && y <= totalHeight {
                                                    let row = Int(y / (rowHeight + spacing))
                                                    
                                                    if row == 2 {
                                                        // Bottom Row
                                                        let col = Int(x / (colWidth + spacing))
                                                        if col == 0 {
                                                            // Chord 6
                                                            index = 6
                                                        }
                                                        // Cols 1 & 2 are Toggles -> Ignore for Drag
                                                    } else if row >= 0 && row < 2 {
                                                        // Top 2 Rows -> Grid
                                                        let col = Int(x / (colWidth + spacing))
                                                        if col >= 0 && col < 3 {
                                                            index = row * 3 + col
                                                        }
                                                    }
                                                }
                                                
                                                // Logic Update: Handle Release if index is nil or changed
                                                if index != lastActiveIndex {
                                                    // Release old
                                                    if let oldIndex = lastActiveIndex, oldIndex < viewModel.currentChords.count {
                                                        viewModel.padUp(viewModel.currentChords[oldIndex])
                                                    }
                                                    
                                                    // Press new
                                                    if let idx = index, idx >= 0 && idx < viewModel.currentChords.count {
                                                        viewModel.padDown(viewModel.currentChords[idx])
                                                        lastActiveIndex = idx
                                                    } else {
                                                        lastActiveIndex = nil
                                                    }
                                                }
                                            }
                                            .onEnded { _ in
                                                if let index = lastActiveIndex, index < viewModel.currentChords.count {
                                                    viewModel.padUp(viewModel.currentChords[index])
                                                }
                                                lastActiveIndex = nil
                                            }
                                    )
                                    
                                    // Spacer for Strum Pad Area (No Gesture Here!)
                                    Color.clear
                                        .frame(width: colWidth, height: (rowHeight * 3) + (spacing * 2))
                                        .allowsHitTesting(false) // Explicitly disable hit testing
                                }
                                .padding(spacing)
                                
                                // Layer 2: Strum Pad (Foreground)
                                HStack(spacing: spacing) {
                                    Spacer() // Push to right
                                    StrumPadContainer(chord: viewModel.activeStrumChord.strumNotes, onStrum: { note in
                                        viewModel.strumNote(note.midiNote)
                                    }, onPress: { note in
                                        viewModel.strumNoteOn(note.midiNote)
                                    }, onRelease: { note in
                                        viewModel.strumNoteOff(note.midiNote)
                                    })
                                    .frame(width: colWidth, height: (rowHeight * 3) + (spacing * 2))
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                                }
                                .padding(spacing)
                                .allowsHitTesting(true)
                            }
                        }
                        .frame(width: geometry.size.width, height: 240) // Increased height for 3 rows equivalent
                        .clipped()
                        
                        Spacer() // Space for future toggles
                    } else {
                        // Fallback for non-small screens if this view is used incorrectly, or could be TabletLayoutView logic
                        // But we will separate TabletLayoutView, so this block might not be needed here if we strictly use this for PhonePortrait.
                        // However, keeping the structure similar to original for safety.
                        EmptyView()
                    }
                }
                .frame(height: footerHeight) // Dynamic height for footer
            }
        }
    }
}
