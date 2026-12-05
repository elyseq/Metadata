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

    @State private var hasPhotoAccess = false

    var body: some View {
        NavigationStack {
            VStack {
                SettingsView(hasPhotoAccess: $hasPhotoAccess)
                NavigationLink(destination: ResultsView()) {
                    Text("Next")
                }.disabled(!hasPhotoAccess)
            }
        }.task {
            let status = await requestAccess()
            hasPhotoAccess = status == .authorized
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.mini)
        .padding(.horizontal, 40)
    }
}



#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
