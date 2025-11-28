//
//  PhoneLandscapeLayout.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/28/25.
//

import SwiftUI

struct PhoneLandscapeLayout: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    @State private var lastActiveIndex: Int? = nil
    
    var body: some View {
        HStack(spacing: 0) {
            // LEFT: Vertical Keys
            GeometryReader { keyGeo in
                let keyHeight = keyGeo.size.height / 7.0
                VStack(spacing: 0) {
                    ForEach(0..<7) { index in
                        if index < viewModel.currentChords.count {
                            let chord = viewModel.currentChords[index]
                            ChordButtonView(
                                chord: chord,
                                isSelected: viewModel.selectedChords.contains(where: { $0.root == chord.root }) || (!viewModel.isChordAutoPlay && viewModel.activeStrumChord.root == chord.root)
                            )
                            .frame(height: keyHeight)
                        }
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let y = value.location.y
                            let index = Int(y / keyHeight)
                            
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
            .frame(width: 80)
            .background(
                Color.gray.opacity(0.1)
                    .ignoresSafeArea(.container, edges: .leading)
            )
            
            // MIDDLE: Header + Display + Transport
            VStack(spacing: 0) {
                // Header (Compact for Landscape)
                HStack {
                    Text("BearChord")
                        .font(.system(.subheadline, design: .monospaced))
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
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.blue)
                    }
                }
                .padding(8)
                .background(Color.gray.opacity(0.1))
                
                DisplayView(viewModel: viewModel)
                    .padding(4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                TransportBarView(viewModel: viewModel)
                    .frame(height: 50)
                    .background(Color.gray.opacity(0.05))
            }
            
            // RIGHT: Vertical Strum Pad (Full Height, Extends to Edge)
            StrumPadContainer(chord: viewModel.activeStrumChord.strumNotes, onStrum: { note in
                viewModel.strumNote(note.midiNote)
            }, onPress: { note in
                viewModel.strumNoteOn(note.midiNote)
            }, onRelease: { note in
                viewModel.strumNoteOff(note.midiNote)
            })
            .frame(width: 80)
            .background(
                Color.gray.opacity(0.1)
                    .ignoresSafeArea(.container, edges: .trailing)
            )
        }
    }
}
