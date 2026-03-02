//
//  TasksSheet.swift
//  garden
//
//  Daily tasks styled with Sprout Lands UI.
//

import SwiftUI

struct TasksSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let tasks: [(String, String, Bool)] = [
        ("Water the garden",     "plant_strawberry_0", false),
        ("Plant a new seed",     "plant_carrot_0",     false),
        ("Send a gift",          "gift_present_0",     false),
        ("Harvest a plant",      "plant_tulip_2",      false),
    ]

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Daily Tasks", dismiss: dismiss)

            VStack(spacing: 8) {
                ForEach(tasks, id: \.0) { task in
                    HStack(spacing: 12) {
                        // Checkbox
                        Image(task.2 ? "ui_special_3_0" : "ui_special_2_0")
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 20, height: 20)

                        // Task icon (pixel art sprite)
                        Image(task.1)
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 28, height: 28)

                        Text(task.0)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(SLColor.text)

                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(SLColor.fill.opacity(0.5))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(SLColor.medium, lineWidth: 1.5)
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)

            Spacer()
        }
    }
}

#Preview {
    TasksSheet()
}
