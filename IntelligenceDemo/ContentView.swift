//
//  ContentView.swift
//  IntelligenceDemo
//
//  Created by Michael Fluharty on 5/2/26.
//

import SwiftUI
import PhotosUI
import Vision

struct ContentView: View {
    @State private var pickedItem: PhotosPickerItem?
    @State private var pickedImage: UIImage?
    @State private var extractedText: String = ""
    @State private var isProcessing: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    PhotosPicker(
                        selection: $pickedItem,
                        matching: .images,
                        photoLibrary: .shared()
                    ) {
                        Label(
                            pickedImage == nil ? "Pick a photo" : "Pick another photo",
                            systemImage: "photo.on.rectangle.angled"
                        )
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if let image = pickedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if isProcessing {
                        HStack {
                            ProgressView()
                            Text("Reading text…")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    } else if !extractedText.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Extracted Text")
                                .font(.headline)
                            Text(extractedText)
                                .textSelection(.enabled)
                        }
                    } else if pickedImage != nil {
                        Text("No text found in this photo.")
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Pick a photo of a page, sign, receipt, or note. The app will read the text on it.")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle("Page Capture")
            .onChange(of: pickedItem) { _, newItem in
                Task { await load(item: newItem) }
            }
        }
    }

    private func load(item: PhotosPickerItem?) async {
        guard let item else { return }
        extractedText = ""
        isProcessing = true
        defer { isProcessing = false }

        guard
            let data = try? await item.loadTransferable(type: Data.self),
            let image = UIImage(data: data)
        else { return }

        pickedImage = image
        extractedText = await recognizeText(in: image)
    }

    private func recognizeText(in image: UIImage) async -> String {
        guard let cgImage = image.cgImage else { return "" }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        do {
            try handler.perform([request])
            let observations = request.results ?? []
            return observations
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
        } catch {
            return "Recognition failed: \(error.localizedDescription)"
        }
    }
}

#Preview {
    ContentView()
}
