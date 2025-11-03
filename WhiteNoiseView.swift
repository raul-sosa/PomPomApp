//
//  WhiteNoiseView.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import SwiftUI
import AVFoundation

struct WhiteNoiseView: View {

    @Binding var selectedSound: String
    @Binding var volume: Double
    @Binding var audioPlayer: AVAudioPlayer?

    @Environment(\.dismiss) var dismiss

    private let availableSounds = [
        "None",
        "Tic-tac",
        "Countdown",
        "Wind With Crickets",
        "Rain",
        "Waves"
    ]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("White Noise")
                    .font(.largeTitle).bold()
                    .foregroundStyle(.white)

                // Volumen
                sectionCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Volume")
                            .font(.headline)
                            .foregroundStyle(.white)
                        HStack {
                            Image(systemName: "speaker.fill")
                            Slider(value: $volume, in: 0...1, step: 0.01) { _ in
                                audioPlayer?.volume = Float(volume)
                            }
                            .tint(.white)
                            Image(systemName: "speaker.wave.3.fill")
                        }
                        .foregroundStyle(.white)
                    }
                }

                // Sonidos
                sectionCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Sounds")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(.bottom, 4)

                        ForEach(availableSounds, id: \.self) { sound in
                            HStack {
                                Text(sound)
                                    .foregroundStyle(.white)
                                Spacer()
                                if selectedSound == sound {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.white) // Marca blanca para seguir el estilo
                                }
                            }
                            .padding(.vertical, 10)
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                selectedSound == sound
                                ? Color.white.opacity(0.10) // Resalta la opción activa de forma sutil
                                : Color.clear
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectSound(sound)
                            }

                            Divider().background(Color.white.opacity(0.1))
                        }
                    }
                }

                Spacer()

                // Botón Confirm con estilo global (blanco/negro)
                Button(action: {
                    if selectedSound == "None" { audioPlayer?.stop() }
                    dismiss()
                }) {
                    Text("Confirm")
                        .font(.headline)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.white)
                        .foregroundStyle(.black)
                        .clipShape(Capsule())
                        .shadow(radius: 10)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.black.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
            }
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(Color.white.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.08), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func selectSound(_ sound: String) {
        audioPlayer?.stop()
        selectedSound = sound
        guard sound != "None" else { return }

        guard let url = Bundle.main.url(forResource: sound, withExtension: "mp3") else {
            print("Missing \(sound).mp3 in bundle")
            return
        }
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.numberOfLoops = -1
            audioPlayer?.volume = Float(volume)
            audioPlayer?.play()
        } catch {
            print("Audio error: \(error.localizedDescription)")
        }
    }
}

struct WhiteNoiseView_Previews: PreviewProvider {
    @State static var s = "None"
    @State static var v = 0.5
    @State static var p: AVAudioPlayer?

    static var previews: some View {
        WhiteNoiseView(selectedSound: $s, volume: $v, audioPlayer: $p)
            .preferredColorScheme(.dark)
    }
}
