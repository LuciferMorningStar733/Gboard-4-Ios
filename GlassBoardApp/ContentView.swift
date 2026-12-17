import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var profile = LocalProfile()
    @State private var sample = ""
    @State private var search = ""
    @State private var entry = ""
    @State private var editing: String?
    @State private var clips: [ClipboardSnippet] = []
    private let store = LocalClipboardStore()
    var body: some View {
        NavigationStack {
            Form {
                Section("Start here") {
                    Text("Settings → General → Keyboard → Keyboards → Add New Keyboard → GlassBoard. Hold the globe to switch. Try typing offline first.")
                    Text("Use the keyboard gear for live controls. This app edits a separate profile. Full Access is optional for clipboard transfer and inline translation.").font(.footnote)
                }
                Section("Playground") {
                    TextField("Type here", text:$sample,axis:.vertical).lineLimit(2...5)
                    TextField("Search field",text:$search).submitLabel(.search)
                }
                Section("Profile") { SettingsPanel(profile:profile,transfer:true,apply:{}) }
                Section("Learned and personal words") {
                    HStack {
                        TextField("Word",text:$entry).autocorrectionDisabled().textInputAutocapitalization(.never)
                        Button(editing == nil ? "Pin" : "Save") {
                            if let old = editing { profile.value.remove(old) }
                            profile.value.words[entry] = 3
                            profile.value.pins.insert(entry)
                            entry = ""
                            editing = nil
                        }.disabled(!Profile.allowed(entry) || (profile.value.words.count >= 512 && editing == nil))
                    }
                    ForEach(profile.value.words.keys.sorted(),id:\.self) { word in
                        HStack {
                            Button(word) { editing = word; entry = word }
                            Spacer()
                            Button(profile.value.pins.contains(word) ? "Unpin" : "Pin") {
                                if profile.value.pins.contains(word) { profile.value.pins.remove(word) }
                                else { profile.value.pins.insert(word) }
                            }
                            Button("Delete",role:.destructive) { profile.value.remove(word) }
                        }.buttonStyle(.borderless)
                    }
                }
                Section("App snippets • tap to copy, then paste in your app") {
                    Button("Save playground text") { store.saveText(sample); clips = store.loadSnippets() }
                    ForEach(clips) { clip in
                        HStack {
                            Button(clip.text ?? "") { UIPasteboard.general.string = clip.text }
                            Spacer()
                            Button(clip.pinned ? "Unpin" : "Pin") { store.togglePin(id:clip.id); clips = store.loadSnippets() }
                            Button("Delete") { store.deleteItem(id:clip.id); clips = store.loadSnippets() }
                        }.buttonStyle(.borderless)
                    }
                    Button("Clear snippets",role:.destructive) { store.clearAll(); clips = [] }
                }
                Section("Manual AI Fix and translation") { ManualAI() }
            }.navigationTitle("GlassBoard").onAppear { clips = store.loadSnippets() }
        }
    }
}
