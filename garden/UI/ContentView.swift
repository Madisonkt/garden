//
//  ContentView.swift
//  garden
//
//  Created by Madison Tomihiro on 3/1/26.
//

import SwiftUI
import SpriteKit

struct ContentView: View {
    @EnvironmentObject var store: GardenStore

    /// Lazily created scene so it persists across SwiftUI redraws.
    @State private var scene: GardenScene = {
        let s = GardenScene(size: CGSize(width: 320, height: 480))
        s.scaleMode = .resizeFill
        s.store = .shared
        return s
    }()

    var body: some View {
        ZStack {
            // Garden green background behind the pixel-art scene
            Color(red: 0.56, green: 0.76, blue: 0.47)
                .ignoresSafeArea()

            // SpriteKit garden scene
            SpriteView(scene: scene)
                .ignoresSafeArea()

            // Overlay UI
            VStack {
                Text("Our Garden")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .shadow(radius: 2)
                    .padding(.top, 48)
                Spacer()
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(GardenStore.shared)
}
