//
//  SequencerView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct SequencerView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    let trackNames = ["KICK", "SNARE", "HAT", "CLAP", "TOM", "SHAKE"]
    let trackColors: [Color] = [.red, .blue, .yellow, .purple, .orange, .green]
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Text("DRUM SEQUENCER")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(Theme.textDark)
                
                Spacer()
                
                Button(action: {
                    withAnimation {
                        viewModel.isSequencerOpen = false
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Theme.textDark)
                        .font(.title2)
                }
            }
            .padding(.horizontal)
            .padding(.top)
            
            // Presets
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach([BearChordViewModel.SequencerPreset.rock, .techno, .hiphop, .funk, .disco], id: \.self) { preset in
                        Button(action: {
                            viewModel.loadPreset(preset)
                        }) {
                            Text(String(describing: preset).uppercased())
                                .font(.caption)
                                .fontWeight(.bold)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Theme.chassisDark)
                                .foregroundColor(Theme.textDark)
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                )
                        }
                    }
                    
                    Button(action: {
                        viewModel.isDrumRunning = false
                    }) {
                        Text("STOP")
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.2))
                            .foregroundColor(.red)
                            .cornerRadius(8)
                    }
                    
                    Button(action: {
                        viewModel.clearSequencer()
                    }) {
                        Text("CLEAR")
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.chassisDark)
                            .foregroundColor(Theme.textDark)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal)
            }
            
            // Rhythm Control (Manual BPM)
            HStack {
                // Toggle
                Toggle("PLAY", isOn: $viewModel.isDrumRunning)
                    .toggleStyle(SwitchToggleStyle(tint: Theme.accent))
                    .labelsHidden()
                
                Text(viewModel.isDrumRunning ? "PLAYING" : "PAUSED")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(Theme.textDark)
                    .frame(width: 60, alignment: .leading)
                
                Spacer()
                
                // BPM Slider
                Text("BPM: \(Int(viewModel.drumBPM))")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(Theme.textDark)
                
                Slider(value: $viewModel.drumBPM, in: 60...200, step: 1)
                    .accentColor(Theme.accent)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Theme.chassisDark)
            .cornerRadius(8)
            .padding(.horizontal)
            
            // Volume Control
            HStack {
                Image(systemName: "speaker.fill")
                    .foregroundColor(Theme.textDark)
                Slider(value: $viewModel.drumVolume, in: 0...1)
                    .accentColor(Theme.accent)
                Image(systemName: "speaker.wave.3.fill")
                    .foregroundColor(Theme.textDark)
            }
            .padding(.horizontal)
            
            // Grid
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(0..<6, id: \.self) { row in
                        HStack(spacing: 8) {
                            // Track Name Button (Tap to Record/Preview)
                            Button(action: {
                                let drumTypes: [SoundManager.DrumType] = [.kick, .snare, .hat, .clap, .tom, .shaker]
                                if row < drumTypes.count {
                                    viewModel.soundManager.playDrum(drumTypes[row])
                                }
                            }) {
                                Text(trackNames[row])
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(Theme.textDark)
                                    .frame(width: 40, alignment: .leading)
                                    .padding(.vertical, 4) // Increase hit area
                                    .background(Color.white.opacity(0.05))
                                    .cornerRadius(4)
                            }
                            
                            // Steps
                            HStack(spacing: 4) {
                                ForEach(0..<16, id: \.self) { col in
                                    Button(action: {
                                        viewModel.toggleStep(row: row, col: col)
                                    }) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(viewModel.sequencerGrid[row][col] ? trackColors[row] : Theme.chassisDark)
                                                .frame(height: 24)
                                            
                                            // Playhead Indicator
                                            if viewModel.currentStep == col && viewModel.isDrumRunning {
                                                RoundedRectangle(cornerRadius: 2)
                                                    .stroke(Color.white, lineWidth: 2)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            
            Spacer()
        }
        .background(Theme.chassis.ignoresSafeArea())
        // Removed fixed frame to allow full height/width in sidebar
        .shadow(color: Color.black.opacity(0.3), radius: 10, x: 5, y: 0)
    }
}
