//
//  TimelineView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/27/25.
//

import SwiftUI

struct TimelineView: View {
    @ObservedObject var viewModel: BearChordViewModel
    
    var body: some View {
        VStack(spacing: 4) {
            // Header: Time & Menu
            HStack {
                Text(timeString(from: viewModel.currentTime))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.green)
                
                Text("/")
                    .font(.caption)
                    .foregroundColor(.gray)
                
                Text(viewModel.masterLoopLength > 0 ? timeString(from: viewModel.masterLoopLength) : "--:--")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.gray)
                
                Spacer()
                
                // Timeline Menu
                Menu {
                    Button("Set 4 Bars (120 BPM)") {
                        viewModel.masterLoopLength = 8.0 // Approx 4 bars at 120
                    }
                    Button("Set 8 Bars (120 BPM)") {
                        viewModel.masterLoopLength = 16.0
                    }
                    Button("Clear Timeline") {
                        viewModel.masterLoopLength = 0
                        viewModel.currentTime = 0
                    }
                    Divider()
                    Text("Current: \(String(format: "%.1f", viewModel.masterLoopLength))s")
                } label: {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 4)
            
            // Slider
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Track
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 4)
                        .cornerRadius(2)
                    
                    // Progress
                    if viewModel.masterLoopLength > 0 {
                        Rectangle()
                            .fill(Color.green)
                            .frame(width: geo.size.width * CGFloat(viewModel.currentTime / viewModel.masterLoopLength), height: 4)
                            .cornerRadius(2)
                    }
                    
                    // Knob (Interactive)
                    if viewModel.masterLoopLength > 0 {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 12, height: 12)
                            .shadow(radius: 1)
                            .offset(x: geo.size.width * CGFloat(viewModel.currentTime / viewModel.masterLoopLength) - 6)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        let progress = max(0, min(1, value.location.x / geo.size.width))
                                        viewModel.currentTime = Double(progress) * viewModel.masterLoopLength
                                    }
                            )
                    }
                }
            }
            .frame(height: 12)
        }
        .padding(8)
        .background(Color.black.opacity(0.8))
        .cornerRadius(8)
    }
    
    private func timeString(from time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        let milliseconds = Int((time.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%02d:%02d.%d", minutes, seconds, milliseconds)
    }
}
