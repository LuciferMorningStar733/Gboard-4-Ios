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
                Section {
                    HStack(spacing:14) {
                        Image("Mark").resizable().scaledToFit().frame(width:60,height:60)
                            .clipShape(RoundedRectangle(cornerRadius:14,style:.continuous))
                        VStack(alignment:.leading,spacing:4) {
                            Text("Redline").font(.title2.bold())
                            Label("Offline typing",systemImage:"checkmark.seal.fill").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Label("Choose Frost Glass from the keyboard gear for a translucent light finish.",systemImage:"circle.lefthalf.filled")
                    Label("Tap sparkles on the keyboard to review a word or phrase with Gemini. Inline AI requires Full Access and separate setup.",systemImage:"sparkles")
                        .font(.subheadline)
                    DisclosureGroup("Add GlassBoard") {
                    Text("Settings → General → Keyboard → Keyboards → Add New Keyboard → GlassBoard. Hold the globe to switch. Try typing offline first.")
                    Text("Use the keyboard gear for live controls. This app edits a separate profile. Full Access is optional for clipboard transfer and inline translation.").font(.footnote)
                }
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
                Section { NavigationLink("Gemini and translation") { Form { ManualAI() }.navigationTitle("AI Fix") } }
            }.navigationTitle("GlassBoard").onAppear { clips = store.loadSnippets() }
        }
    }
}
