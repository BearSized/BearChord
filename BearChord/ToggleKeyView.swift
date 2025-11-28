//
//  ToggleKeyView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/28/25.
//

import SwiftUI

struct ToggleKeyView: View {
    let icon: String
    let label: String
    let isActive: Bool
    let activeColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(isActive ? activeColor.opacity(0.2) : Color.black.opacity(0.3))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isActive ? activeColor : Color.gray.opacity(0.3), lineWidth: 2)
                    )
                
                VStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.system(size: 24))
                        .foregroundColor(isActive ? activeColor : .gray)
                    
                    Text(label)
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(isActive ? activeColor : .gray)
                }
            }
        }
        .buttonStyle(PlainButtonStyle()) // Prevent default button press effect from interfering
        .highPriorityGesture(TapGesture().onEnded { action() }) // Ensure tap works
    }
}
