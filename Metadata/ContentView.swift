//
//  ContentView.swift
//  Metadata
//
//  Created by Elyse Q on 11/8/26.
//

import SwiftUI
import SwiftData
import Photos

struct ContentView: View {

    @State private var hasPhotoAccess = Metadata.hasPhotoAccess()

    var body: some View {
        NavigationStack {
            VStack {
                SettingsView(hasPhotoAccess: $hasPhotoAccess)
                NavigationLink(destination: ResultsView()) {
                    Text("Next")
                }.disabled(!hasPhotoAccess)
            }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.mini)
    }
}



#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
