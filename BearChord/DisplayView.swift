//
//  DisplayView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct DisplayView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    var body: some View {
        GeometryReader { geometry in
            let isSmall = geometry.size.height < 150
            
            VStack(spacing: isSmall ? 4 : 8) {
                // Header Row (Menu + Status + Channel)
                HStack {
                    Button(action: {
                        withAnimation {
                            viewModel.isSettingsOpen.toggle()
                        }
                    }) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: isSmall ? 16 : 20))
                            .foregroundColor(.green)
                            .padding(8)
                            .background(Color.green.opacity(0.1))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text("STATUS: \(viewModel.isRecording ? "REC" : "PLAY")")
                        .font(.system(size: isSmall ? 10 : 12, design: .monospaced))
                        .foregroundColor(viewModel.isRecording ? .red : .green)
                        .minimumScaleFactor(0.8)
                    
                    Spacer()
                    
                    Text("CH: \(viewModel.selectedChannelIndex + 1)")
                        .font(.system(size: isSmall ? 10 : 12, design: .monospaced))
                        .foregroundColor(.green)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 4).padding(.bottom, isSmall ? 2 : 4)
                
                Divider()
                    .background(Color.green.opacity(0.3))
                
                Spacer()
                
                // Content Group
                if viewModel.isSettingsOpen {
                    // Inline Settings Menu
                    ScrollView {
                        GlobalControlsView(viewModel: viewModel)
                            .padding(.vertical)
                    }
                    .transition(.opacity)
                } else {
                    // Standard Display Content
                    VStack(spacing: 16) {
                        // Main Info
                        VStack(spacing: 4) {
                            Text("HELLO WORLD")
                                .font(.system(size: isSmall ? 24 : 40, weight: .bold, design: .monospaced))
                                .foregroundColor(.green)
                                .shadow(color: .green.opacity(0.5), radius: 5)
                                .minimumScaleFactor(0.5)
                        }
                        
                        // Secondary Info
                        Text(viewModel.displayNotes)
                            .font(.system(size: isSmall ? 10 : 12, design: .monospaced))
                            .foregroundColor(Color.green.opacity(0.9))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.8)
                        
                        Spacer()
                        
                        // Timeline
                        TimelineView(viewModel: viewModel)
                    }
                    .transition(.opacity)
                }
                
                Spacer()
            }
            .padding(isSmall ? 8 : 16)
            .background(Color.black)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray, lineWidth: 4)
            )
            .shadow(color: Color.black.opacity(0.3), radius: 4, x: 0, y: 2)
        }
    }
}
