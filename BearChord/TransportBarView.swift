//
//  TransportBarView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/27/25.
//

import SwiftUI

struct TransportBarView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    @State private var activeAlert: ActiveAlert?
    
    var body: some View {
        HStack(spacing: 12) {
            // Group 1: Channels (Dropdown) & Add
            HStack(spacing: 8) {
                // Channel Dropdown
                Menu {
                    ForEach(viewModel.channels.indices, id: \.self) { index in
                        Button(action: {
                            viewModel.selectedChannelIndex = index
                        }) {
                            HStack {
                                if viewModel.channels[index].type == .audio {
                                    Image(systemName: "mic.fill")
                                } else {
                                    Text("Channel \(index + 1)")
                                }
                                if viewModel.selectedChannelIndex == index {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Text("CH \(viewModel.selectedChannelIndex + 1)")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .cornerRadius(8)
                    .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
                }
                
                // Add Buttons (Condensed)
                if viewModel.channels.count < 6 {
                    Menu {
                        Button("Add Instrument", action: { viewModel.addChannel() })
                        Button("Add Vocal", action: { viewModel.addVocalChannel() })
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .shadow(color: Color.blue.opacity(0.3), radius: 2, x: 0, y: 1)
                    }
                }
            }
            .padding(6)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)
            
            Spacer()
            
            // Group 2: Transport Controls
            HStack(spacing: 12) {
                // Mic (New Layer & Record)
                Button(action: { viewModel.recordNewMicLayer() }) {
                    let isMicActive = viewModel.isRecording && viewModel.channels[viewModel.selectedChannelIndex].type == .audio
                    Image(systemName: "mic.fill")
                        .font(.system(size: 18))
                        .foregroundColor(isMicActive ? .white : .red)
                        .frame(width: 40, height: 40)
                        .background(isMicActive ? Color.red : Color.white)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                }
                
                // Record (Toggle Current)
                Button(action: { viewModel.toggleRecording() }) {
                    Circle()
                        .fill(viewModel.isRecording ? Color.red : Color.white)
                        .frame(width: 40, height: 40)
                        .overlay(
                            Circle()
                                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                        )
                        .overlay(
                            Circle()
                                .fill(viewModel.isRecording ? Color.white : Color.red)
                                .frame(width: 16, height: 16)
                        )
                        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                }
                
                // Global Play/Pause
                Button(action: { viewModel.togglePlayback() }) {
                    Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 18))
                        .foregroundColor(viewModel.isPlaying ? .orange : .green)
                        .frame(width: 40, height: 40)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                }
                
                // Trash (Delete/Clear)
                Image(systemName: "trash")
                    .font(.system(size: 16))
                    .foregroundColor(.red)
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                    .onTapGesture {
                        if viewModel.channels.count > 1 {
                            activeAlert = .deleteChannel
                        } else {
                            activeAlert = .clearChannel
                        }
                    }
                    .onLongPressGesture(minimumDuration: 1.0) {
                        activeAlert = .clearAll
                    }
            }
            .padding(6)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)
        }
        .padding(.horizontal)
        .frame(height: 60) // Reduced height
        .alert(item: $activeAlert) { alertType in
            switch alertType {
            case .deleteChannel:
                return Alert(
                    title: Text("Delete Channel?"),
                    message: Text("Are you sure you want to delete this channel?"),
                    primaryButton: .destructive(Text("Delete")) {
                        // Delay to allow alert to dismiss smoothly
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            viewModel.deleteChannel()
                        }
                    },
                    secondaryButton: .cancel()
                )
            case .clearChannel:
                return Alert(
                    title: Text("Clear Channel?"),
                    message: Text("Are you sure you want to clear the content of this channel?"),
                    primaryButton: .destructive(Text("Clear")) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            viewModel.clearChannel()
                        }
                    },
                    secondaryButton: .cancel()
                )
            case .clearAll:
                return Alert(
                    title: Text("Clear All Channels?"),
                    message: Text("This will delete all channels and reset the song. This cannot be undone."),
                    primaryButton: .destructive(Text("Clear All")) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            viewModel.clearAllChannels()
                        }
                    },
                    secondaryButton: .cancel()
                )
            }
        }
    }
}

enum ActiveAlert: Int, Identifiable {
    case deleteChannel
    case clearChannel
    case clearAll
    
    var id: Int { rawValue }
}

