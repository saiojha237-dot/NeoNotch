import AppKit
import SwiftUI

struct NotesTabView: View {
    @ObservedObject var state: AppState
    @State private var draftTitle = ""
    @State private var draftBody = ""
    @State private var isComposing = false

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Quick Notes")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text("• Pin to Lock Screen")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                Button {
                    isComposing.toggle()
                    if !isComposing {
                        draftTitle = ""
                        draftBody = ""
                    }
                } label: {
                    Label(isComposing ? "Cancel" : "New", systemImage: isComposing ? "xmark" : "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(.plain)
            }

            if isComposing {
                VStack(spacing: 8) {
                    TextField("Note title…", text: $draftTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))

                    TextEditor(text: $draftBody)
                        .scrollContentBackground(.hidden)
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                        .padding(6)
                        .frame(height: 82)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))

                    HStack {
                        Spacer()
                        Button("Save & Pin") {
                            state.addNote(title: draftTitle, body: draftBody, pin: true)
                            draftTitle = ""
                            draftBody = ""
                            isComposing = false
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)

                        Button("Save") {
                            state.addNote(title: draftTitle, body: draftBody, pin: false)
                            draftTitle = ""
                            draftBody = ""
                            isComposing = false
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 8) {
                        if state.notes.isEmpty {
                            Text("No notes yet. Tap New to add one.")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.5))
                                .padding(.top, 40)
                        } else {
                            ForEach(state.notes) { note in
                                noteRow(note)
                            }
                        }
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    private func noteRow(_ note: QuickNote) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(note.isPinned ? Color.yellow : Color.white.opacity(0.3))
                .frame(width: 7, height: 7)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(note.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if note.isPinned {
                        Text("LOCK")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.yellow))
                    }
                }
                Text(note.body)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(2)
            }

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                Button {
                    state.togglePinNote(id: note.id)
                } label: {
                    Image(systemName: note.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 11))
                        .foregroundStyle(note.isPinned ? .yellow : .white.opacity(0.55))
                }
                .buttonStyle(.plain)
                .help("Pin to Lock Screen")

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString("\(note.title)\n\(note.body)", forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .buttonStyle(.plain)
                .help("Copy note")

                Button {
                    state.deleteNote(id: note.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundStyle(.red.opacity(0.75))
                }
                .buttonStyle(.plain)
                .help("Delete note")
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(note.isPinned ? 0.11 : 0.05))
        )
    }
}
