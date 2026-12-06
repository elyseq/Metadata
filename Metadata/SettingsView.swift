//
//  SettingsView.swift
//  Metadata
//
//  Created by Rocky Slaymaker on 11/14/26.
//

import SwiftUI
import Photos

struct SettingsView: View {
    
    @Binding var hasPhotoAccess: Bool
    
    var body: some View {
        VStack {
            Text("Welcome")
                .font(.largeTitle)
            
            Text("Current Photo Library Access: \(getAccessStatusString())")

            Button((getAccessStatus() == .notDetermined) ? "Allow Photo Library Access" : "Go to Settings") {
                Task {
                    _ = await requestAccess();
                    hasPhotoAccess = Metadata.hasPhotoAccess()
                }
            }
        }
    }
}

struct SettingsViewPreview: PreviewProvider {
  @State static var hasPhotoAccess = true
  static var previews: some View {
      SettingsView(hasPhotoAccess: $hasPhotoAccess)
  }
}
