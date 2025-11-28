//
//  ContentView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/26/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var viewModel = BearChordViewModel()
    
    var body: some View {
        GeometryReader { geometry in
            let isPortrait = geometry.size.height > geometry.size.width
            let isSmallScreen = geometry.size.width < 600 // Treat all iPhones (Portrait) as small screen
            let isPhoneLandscape = !isPortrait && geometry.size.height < 500 // Detect iPhone Landscape
            
            ZStack {
                Color.white.ignoresSafeArea()
                
                if isPhoneLandscape {
                    PhoneLandscapeLayout(
                        viewModel: viewModel
                    )
                } else if isSmallScreen {
                    PhonePortraitLayout(
                        viewModel: viewModel,
                        geometry: geometry,
                        isSmallScreen: isSmallScreen
                    )
                } else {
                    TabletLayoutView(
                        viewModel: viewModel,
                        geometry: geometry
                    )
                }
            }
        }
        // File Exporter
        .sheet(isPresented: $viewModel.isShowingProjectList) {
            SongListView(viewModel: viewModel)
        }
    }
}

// Helper for specific corner rounding
struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

#Preview {
    ContentView()
}
