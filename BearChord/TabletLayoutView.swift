//
//  TabletLayoutView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/28/25.
//

import SwiftUI

struct TabletLayoutView: View {
    @ObservedObject var viewModel: BearChordViewModel
    let geometry: GeometryProxy
    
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
            
            // Layout Constants
            let _ = geometry.size.height > geometry.size.width // Unused isPortrait
            let isSmallScreen = false // Tablet is not small screen
            let footerHeight: CGFloat = (isSmallScreen ? 180 : 240)
            let middleHeight = geometry.size.height - footerHeight
            
            VStack(spacing: 0) {
                // Row 2: Middle Section (Display & Controls)
                DisplayView(viewModel: viewModel)
                    .padding(16)
                    .frame(width: geometry.size.width, height: middleHeight)
                    .clipped()
                
                // Row 3: Footer Section (Transport, Keys & StrumPad)
                VStack(spacing: 0) {
                    Spacer() // Push controls to bottom
                    
                    // Transport Bar (Sections & Record)
                    TransportBarView(viewModel: viewModel)
                        .frame(height: 60)
                        .background(Color.gray.opacity(0.05))
                    
                    // Large Screen: Split Layout
                    HStack(spacing: 0) {
                        // Piano Keys (75%)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(viewModel.currentChords.enumerated()), id: \.element.id) { index, chord in
                                    ChordButtonView(
                                        chord: chord,
                                        isSelected: viewModel.selectedChords.contains(where: { $0.root == chord.root })
                                    )
                                    .frame(width: 60)
                                }
                            }
                            .padding(.horizontal)
                            .padding(.bottom)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let location = value.location
                                        let width = 60.0
                                        let spacing = 8.0
                                        let itemWidth = width + spacing
                                        let adjustedX = location.x - 16
                                        let index = Int(adjustedX / itemWidth)
                                        
                                        if index >= 0 && index < viewModel.currentChords.count {
                                            if index != lastActiveIndex {
                                                if let oldIndex = lastActiveIndex, oldIndex < viewModel.currentChords.count {
                                                    viewModel.padUp(viewModel.currentChords[oldIndex])
                                                }
                                                viewModel.padDown(viewModel.currentChords[index])
                                                lastActiveIndex = index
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
                        }
                        .frame(width: geometry.size.width * 0.75, height: footerHeight - 100)
                        
                        // Strum Pad (Remaining Width)
                        StrumPadContainer(chord: viewModel.activeStrumChord.strumNotes, onStrum: { note in
                            viewModel.strumNote(note.midiNote)
                        }, onPress: { note in
                            viewModel.strumNoteOn(note.midiNote)
                        }, onRelease: { note in
                            viewModel.strumNoteOff(note.midiNote)
                        })
                        .padding(.bottom)
                        .padding(.trailing)
                        .frame(maxWidth: .infinity)
                    }
                    .frame(height: footerHeight - 80) // Remaining height for keys
                }
                .frame(height: footerHeight) // Dynamic height for footer
            }
        }
    }
}
