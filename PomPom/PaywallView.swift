//
//  PaywallView.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "shield.checkerboard")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundStyle(.green)

                Text("Streak Protector")
                    .font(.largeTitle).bold()
                    .foregroundStyle(.white)

                Text("Protect your streak even if you miss a day. Keep growing your forest without interruptions.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal)

                VStack(spacing: 12) {
                    paywallOption(title: "1 Protector", price: "$0.99")
                    paywallOption(title: "5 Protectors", price: "$3.99")
                    paywallOption(title: "10 Protectors", price: "$6.99")
                }
                .padding(.horizontal)

                Spacer()

                Button {
                    // No-op (ficticio)
                    dismiss()
                } label: {
                    Text("Maybe later")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white.opacity(0.12))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .background(Color.black.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(.white)
                    }
                }
            }
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private func paywallOption(title: String, price: String) -> some View {
        Button {
            // Ficticio: no realizar compras
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("One-time purchase")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Text(price)
                    .font(.headline).bold()
                    .foregroundStyle(.white)
            }
            .padding()
            .background(Color.white.opacity(0.08))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PaywallView()
        .preferredColorScheme(.dark)
}
