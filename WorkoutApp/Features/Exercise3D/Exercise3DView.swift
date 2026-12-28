import SwiftUI

/// The 3D data, looked up once. `nil` when `scripts/fetch_3d_exercises.py` has not been run.
@available(iOS 18.0, *)
enum Exercise3DStore {
    static let library: ExerciseLibrary? = Bundle.main.resourceURL.map {
        ExerciseLibrary(folder: $0.appending(path: "Exercise3DData"))
    }

    private static let byID: [String: Exercise] = {
        let all = (try? library?.exercises()) ?? []
        return Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }()

    static func exercise(forCatalogID id: String) -> Exercise? {
        Exercise3DMap.ids[id].flatMap { byID[$0] }
    }
}

/// The animated 3D model when there is one, otherwise the catalog photo.
struct ExerciseVisualView: View {
    let exercise: CatalogExercise

    var body: some View {
        if #available(iOS 18.0, *),
           let library = Exercise3DStore.library,
           let model = Exercise3DStore.exercise(forCatalogID: exercise.id) {
            Exercise3DView(exercise: model, library: library, accent: .red, photo: photo)
                .id(model.id)
        } else {
            photo
        }
    }

    private var photo: ExercisePhotoView {
        ExercisePhotoView(
            assetName: ExerciseCatalog.imageAssetName(for: exercise),
            caption: exercise.name,
            symbolName: "figure.strengthtraining.traditional",
            showCaption: false
        )
    }
}

@available(iOS 18.0, *)
private struct Exercise3DView: View {
    let exercise: Exercise
    let library: ExerciseLibrary
    let accent: Color
    let photo: ExercisePhotoView

    @AppStorage("exercise3D.sex") private var sexRaw = ExerciseSex.male.rawValue
    @Environment(\.colorScheme) private var colorScheme
    @State private var playing = true
    @State private var showPhoto = false
    @State private var mistake: Exercise.Mistake?
    @State private var showWrong = true

    private var sex: ExerciseSex { ExerciseSex(rawValue: sexRaw) ?? .male }

    /// "Rushing the reps" applies to any lift, so it is not listed.
    private var mistakes: [Exercise.Mistake] { exercise.mistakes.filter { $0.label != "Rushing the reps" } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showPhoto {
                photo
            } else {
                ExercisePlayer(
                    exercise,
                    sex: sex,
                    library: library,
                    playing: playing,
                    mistake: mistake,
                    wrong: showWrong,
                    theme: colorScheme == .dark ? .dark : .softBlue,
                    accent: accent
                )
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityLabel("3D animation of \(exercise.name)")
            }

            HStack {
                Button {
                    playing.toggle()
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(playing ? "Pause" : "Play")
                .disabled(showPhoto)

                // Newer movements have no photo to switch to.
                if UIImage(named: photo.assetName) != nil {
                    Button {
                        showPhoto.toggle()
                    } label: {
                        Image(systemName: showPhoto ? "rotate.3d" : "photo")
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel(showPhoto ? "Show 3D animation" : "Show movement photo")
                }

                Spacer()

                Picker("Body", selection: $sexRaw) {
                    Text("Male").tag(ExerciseSex.male.rawValue)
                    Text("Female").tag(ExerciseSex.female.rawValue)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 180)
                .disabled(showPhoto)
            }

            if !showPhoto && !mistakes.isEmpty {
                Text("Common mistakes")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(mistakes) { item in
                            Button(item.label) {
                                mistake = mistake == item ? nil : item
                                showWrong = true
                            }
                            .buttonStyle(.bordered)
                            .tint(mistake == item ? accent : .secondary)
                            .accessibilityAddTraits(mistake == item ? .isSelected : [])
                        }
                    }
                }

                if mistake != nil {
                    Picker("Form", selection: $showWrong) {
                        Text("Mistake").tag(true)
                        Text("Correct").tag(false)
                    }
                    .pickerStyle(.segmented)
                }
            }

            if !showPhoto {
                Text("Drag to turn, pinch to zoom, tap a muscle to isolate it.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
