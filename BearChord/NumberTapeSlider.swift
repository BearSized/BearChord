//
//  NumberTapeSlider.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI

struct NumberTapeSlider: View {
    let label: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let color: Color
    var customLabels: [String]? = nil
    
    var body: some View {
        VStack(spacing: 4) {
            // Label
            Text(label)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            
            // Tape Window
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.black)
                    .frame(height: 40)
                
                // Scrolling Tape
                GeometryReader { geometry in
                    ScrollView(.horizontal, showsIndicators: false) {
                        ScrollViewReader { proxy in
                            HStack(spacing: 15) {
                                ForEach(range, id: \.self) { number in
                                    Text(customLabels != nil ? customLabels![number] : "\(number)")
                                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                                        .foregroundColor(value == number ? color : .gray)
                                        .frame(width: 30)
                                        .id(number)
                                        .onTapGesture {
                                            withAnimation {
                                                value = number
                                                proxy.scrollTo(number, anchor: .center)
                                            }
                                        }
                                }
                            }
                            .padding(.horizontal, (geometry.size.width / 2) - 15) // Center first/last item (30/2 = 15)
                            .onAppear {
                                proxy.scrollTo(value, anchor: .center)
                            }
                            .onChange(of: value) { _, newValue in
                                withAnimation {
                                    proxy.scrollTo(newValue, anchor: .center)
                                }
                            }
                        }
                    }
                }
                .frame(height: 40)
                .frame(maxWidth: .infinity)
                .mask(
                    LinearGradient(
                        gradient: Gradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.15),
                            .init(color: .black, location: 0.85),
                            .init(color: .clear, location: 1)
                        ]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                
                // Center Indicator (Cursor)
                Rectangle()
                    .fill(color)
                    .frame(width: 2, height: 20)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(color.opacity(0.5), lineWidth: 2)
            )
        }
    }
}
