//
//  SongListView.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/28/25.
//

import SwiftUI

struct SongListView: View {
    @ObservedObject var viewModel: BearChordViewModel
    @Environment(\.presentationMode) var presentationMode
    
    @State private var songs: [URL] = []
    
    var body: some View {
        NavigationView {
            List {
                ForEach(songs, id: \.self) { url in
                    Button(action: {
                        viewModel.loadProject(url: url)
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        HStack {
                            Text(url.lastPathComponent)
                                .font(.headline)
                            Spacer()
                            if viewModel.currentProjectURL == url {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .onDelete(perform: deleteSong)
            }
            .navigationTitle("My Songs")
            .navigationBarItems(
                leading: Button("Close") {
                    presentationMode.wrappedValue.dismiss()
                },
                trailing: Button(action: {
                    viewModel.createNewProject()
                    refreshList()
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "plus")
                }
            )
            .onAppear {
                refreshList()
            }
        }
    }
    
    private func refreshList() {
        songs = ProjectManager.shared.listSongs()
    }
    
    private func deleteSong(at offsets: IndexSet) {
        offsets.forEach { index in
            let url = songs[index]
            ProjectManager.shared.deleteSong(at: url)
        }
        refreshList()
    }
}
