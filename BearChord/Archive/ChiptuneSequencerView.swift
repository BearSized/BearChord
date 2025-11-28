//
//  ChiptuneSequencerView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct ChiptuneSequencerView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    let trackNames = ["COIN", "JUMP", "LASER", "POWER", "BLIP"]
    let trackColors: [Color] = [.yellow, .green, .red, .orange, .cyan]
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Button(action: {
                    withAnimation {
                        viewModel.isChiptuneOpen = false
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                }
                
                Spacer()
                
                Text("8-BIT FX")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
                    .fontDesign(.monospaced)
            }
            .padding(.horizontal)
            .padding(.top)
            
            // Presets
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach([BearChordViewModel.ChiptunePreset.adventure, .dungeon, .boss], id: \.self) { preset in
                        Button(action: {
                            viewModel.loadChiptunePreset(preset)
                        }) {
                            Text(String(describing: preset).uppercased())
                                .font(.caption)
                                .fontWeight(.bold)
                                .fontDesign(.monospaced)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.black)
                                .foregroundColor(.green)
                                .cornerRadius(4)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(Color.green, lineWidth: 1)
                                )
                        }
                    }
                    
                    Button(action: {
                        viewModel.isChiptuneRunning = false
                    }) {
                        Text("STOP")
                            .font(.caption)
                            .fontWeight(.bold)
                            .fontDesign(.monospaced)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.2))
                            .foregroundColor(.red)
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.red, lineWidth: 1)
                            )
                    }
                    
                    Button(action: {
                        viewModel.clearChiptune()
                    }) {
                        Text("CLEAR")
                            .font(.caption)
                            .fontWeight(.bold)
                            .fontDesign(.monospaced)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.black)
                            .foregroundColor(.green)
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.green, lineWidth: 1)
                            )
                    }
                }
                .padding(.horizontal)
            }
            
            // Rhythm Control (Manual BPM)
            HStack {
                // Toggle
                Toggle("PLAY", isOn: $viewModel.isChiptuneRunning)
                    .toggleStyle(SwitchToggleStyle(tint: .green))
                    .labelsHidden()
                
                Text(viewModel.isChiptuneRunning ? "PLAYING" : "PAUSED")
                    .font(.caption)
                    .fontWeight(.bold)
                    .fontDesign(.monospaced)
                    .foregroundColor(.green)
                    .frame(width: 60, alignment: .leading)
                
                Spacer()
                
                // BPM Slider
                Text("BPM: \(Int(viewModel.chiptuneBPM))")
                    .font(.caption)
                    .fontWeight(.bold)
                    .fontDesign(.monospaced)
                    .foregroundColor(.green)
                
                Slider(value: $viewModel.chiptuneBPM, in: 60...200, step: 1)
                    .accentColor(.green)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color.black)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.green.opacity(0.5), lineWidth: 1)
            )
            .padding(.horizontal)
            
            // Volume Control
            HStack {
                Image(systemName: "speaker.fill")
                    .foregroundColor(.green)
                Slider(value: $viewModel.chiptuneVolume, in: 0...1)
                    .accentColor(.green)
                Image(systemName: "speaker.wave.3.fill")
                    .foregroundColor(.green)
            }
            .padding(.horizontal)
            
            // Grid
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(0..<5, id: \.self) { row in
                        HStack(spacing: 8) {
                            // Track Name Button (Tap to Record/Preview)
                            Button(action: {
                                let chiptuneTypes: [SoundManager.ChiptuneType] = [.coin, .jump, .laser, .powerUp, .blip]
                                if row < chiptuneTypes.count {
                                    viewModel.soundManager.playChiptune(chiptuneTypes[row])
                                }
                            }) {
                                Text(trackNames[row])
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.green)
                                    .frame(width: 40, alignment: .leading)
                                    .padding(.vertical, 4)
                                    .background(Color.green.opacity(0.1))
                                    .cornerRadius(4)
                            }
                            
                            // Steps
                            HStack(spacing: 4) {
                                ForEach(0..<16, id: \.self) { col in
                                    Button(action: {
                                        viewModel.toggleChiptuneStep(row: row, col: col)
                                    }) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(viewModel.chiptuneGrid[row][col] ? trackColors[row] : Color.black)
                                                .frame(height: 24)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 2)
                                                        .stroke(Color.green.opacity(0.3), lineWidth: 1)
                                                )
                                            
                                            // Playhead Indicator
                                            if viewModel.currentChiptuneStep == col && viewModel.isChiptuneRunning {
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
        .background(Color(red: 0.1, green: 0.1, blue: 0.1).ignoresSafeArea()) // Dark retro background
        .shadow(color: Color.black.opacity(0.5), radius: 10, x: -5, y: 0)
    }
}
