//
//  CustomizeSheet.swift
//  garden
//
//  Customization screen styled with Sprout Lands UI.
//

import SwiftUI

struct CustomizeSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Customize", dismiss: dismiss)

            Spacer()

            VStack(spacing: 16) {
                Image("ui_wicon_3_2")
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 56, height: 56)

                Text("Customize")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(SLColor.text)

                Text("Themes, decorations, and more.\nComing soon.")
                    .font(.system(size: 14))
                    .foregroundStyle(SLColor.textLight)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
    }
}

#Preview {
    CustomizeSheet()
}
