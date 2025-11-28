//
//  ProjectManager.swift
//  BearChord
//
//  Created by Styles Vazquez on 11/28/25.
//

import Foundation

class ProjectManager {
    static let shared = ProjectManager()
    
    private let fileManager = FileManager.default
    
    // MARK: - Paths
    
    private var documentsDirectory: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    private var songsDirectory: URL {
        documentsDirectory.appendingPathComponent("Songs")
    }
    
    init() {
        createSongsDirectoryIfNeeded()
    }
    
    private func createSongsDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: songsDirectory.path) {
            do {
                try fileManager.createDirectory(at: songsDirectory, withIntermediateDirectories: true, attributes: nil)
            } catch {
                print("Error creating Songs directory: \(error)")
            }
        }
    }
    
    // MARK: - CRUD
    
    func createNewSong(name: String? = nil) -> URL? {
        let songName = name ?? generateUniqueSongName()
        let songURL = songsDirectory.appendingPathComponent(songName)
        
        do {
            try fileManager.createDirectory(at: songURL, withIntermediateDirectories: true, attributes: nil)
            
            // Create recordings directory inside
            let recordingsURL = songURL.appendingPathComponent("recordings")
            try fileManager.createDirectory(at: recordingsURL, withIntermediateDirectories: true, attributes: nil)
            
            return songURL
        } catch {
            print("Error creating new song: \(error)")
            return nil
        }
    }
    
    func saveSong(data: BearChordDocumentData, to url: URL) {
        let fileURL = url.appendingPathComponent("song.json")
        
        do {
            let jsonData = try JSONEncoder().encode(data)
            try jsonData.write(to: fileURL, options: .atomic)
            print("Saved song to \(fileURL.path)")
        } catch {
            print("Error saving song: \(error)")
        }
    }
    
    func loadSong(from url: URL) -> BearChordDocumentData? {
        let fileURL = url.appendingPathComponent("song.json")
        
        guard fileManager.fileExists(atPath: fileURL.path) else {
            print("No song.json found at \(fileURL.path)")
            return nil
        }
        
        do {
            let data = try Data(contentsOf: fileURL)
            let documentData = try JSONDecoder().decode(BearChordDocumentData.self, from: data)
            return documentData
        } catch {
            print("Error loading song: \(error)")
            return nil
        }
    }
    
    func listSongs() -> [URL] {
        do {
            let urls = try fileManager.contentsOfDirectory(at: songsDirectory, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            // Filter for directories that look like songs (optional check)
            return urls.filter { $0.hasDirectoryPath }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        } catch {
            print("Error listing songs: \(error)")
            return []
        }
    }
    
    func deleteSong(at url: URL) {
        do {
            try fileManager.removeItem(at: url)
        } catch {
            print("Error deleting song: \(error)")
        }
    }
    
    func renameSong(at url: URL, to newName: String) -> URL? {
        let newURL = songsDirectory.appendingPathComponent(newName)
        
        do {
            try fileManager.moveItem(at: url, to: newURL)
            return newURL
        } catch {
            print("Error renaming song: \(error)")
            return nil
        }
    }
    
    // MARK: - Helpers
    
    private func generateUniqueSongName() -> String {
        var counter = 1
        var name = "Untitled \(counter)"
        
        while fileManager.fileExists(atPath: songsDirectory.appendingPathComponent(name).path) {
            counter += 1
            name = "Untitled \(counter)"
        }
        
        return name
    }
    
    // Helper to get the recordings directory for a project
    func recordingsDirectory(for projectURL: URL) -> URL {
        let dir = projectURL.appendingPathComponent("recordings")
        // Ensure it exists
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }
        return dir
    }
}
