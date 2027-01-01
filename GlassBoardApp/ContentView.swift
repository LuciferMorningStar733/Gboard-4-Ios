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
    @State private var query=""
    @AppStorage("host.appearance") private var look=0
    private func matches(_ text:String)->Bool { query.isEmpty || text.localizedCaseInsensitiveContains(query) }
    var body:some View {
        TabView {
            page("Typing","textformat",[.typing,.data],0)
            page("Keyboard","keyboard",[.layout,.hold,.emoji,.bar],1)
            page("Style","slider.horizontal.3",[.style,.effects],2)
            page("Tools","wrench.and.screwdriver",[.bar],3)
            page("Synapse","gearshape",[.data],4)
        }.background(LinkedSettings(profile:profile)).preferredColorScheme(look==0 ? nil : (look==1 ? .light : .dark))
    }
    private func page(_ title:String,_ icon:String,_ groups:[ControlGroup],_ index:Int)->some View {
        NavigationStack {
            Form {
                if query.isEmpty && (index==1 || index==2) {
                    Section { BoardPreview(profile:profile) }
                }
                if index==1 && matches("Match keyboard screenshot photo layout") {
                    NavigationLink("Match a keyboard screenshot"){PhotoLayout(profile:profile)}
                }
                if query.isEmpty && index==0 { intro }
                if !query.isEmpty {
                    if matches("Local typing practice calibration benchmark accuracy WPM"){NavigationLink("Local typing practice and calibration"){PhysicalQAView()}}
                    if matches("My info email phone address shortcuts abbreviation") {
                        NavigationLink("Shortcuts and my info") { Form { PersonalTools(profile:profile,access:true) } }
                    }
                    if matches("AI edits translation dictation API key Gemini DeepL speech") {
                        NavigationLink("AI and voice") { Form { ManualAI() } }
                    }
                    if matches("Clipboard history snippets") { snippets }
                    if matches("dictionary words pins") { dictionary }
                    if matches("updates OTA SideStore backup sync import privacy help guide tips support licenses") { support }
                }
                ForEach(query.isEmpty ? groups : ControlGroup.allCases) { group in
                    if matches(group.keywords+" "+group.rawValue) {
                        Section {
                            DisclosureGroup {
                                Controls(profile:profile,group:group)
                            } label: { Label(group.rawValue,systemImage:group.icon) }
                        }
                    }
                }
                if (query.isEmpty && [0,1,2,3].contains(index)) || (!query.isEmpty && matches("profile transfer height size keys theme glass colour custom drag key shape rounded capsule oval circle soft square squared")) {
                    Section("Profile and transfer") { SettingsPanel(profile:profile,transfer:true,apply:{}) }
                }
                if query.isEmpty && index==0 { dictionary }
                if query.isEmpty && index==3 {
                    Section("Keyboard tools") {
                        NavigationLink("Shortcuts and my info") { Form { PersonalTools(profile:profile,access:true) }.navigationTitle("Quick insert") }
                        NavigationLink("AI edits, translation and dictation") { Form { ManualAI() }.navigationTitle("AI and voice") }
                    }
                    snippets
                }
                if query.isEmpty && index==4 { support }
            }.navigationTitle(title).searchable(text:$query,prompt:"Search settings")
            .onAppear { clips=store.loadSnippets() }
        }.tabItem { Label(title,systemImage:icon) }
    }
    @ViewBuilder private var support:some View {
        Section("App appearance") {
            Picker("Appearance",selection:$look) {
                Text("Auto").tag(0);Text("Light").tag(1);Text("Dark").tag(2)
            }.pickerStyle(.segmented)
        }
        Section("SideStore updates") {
            Link(destination:URL(string:"sidestore://source?url=https%3A%2F%2Fgithub.com%2FLuciferMorningStar733%2FGboard-4-Ios%2Freleases%2Fdownload%2Fsynapse-ota%2Fsource.json")!) {
                Label("Add Synapse to SideStore",systemImage:"arrow.down.circle")
            }
            Button("Copy source URL") {
                UIPasteboard.general.string="https://github.com/LuciferMorningStar733/Gboard-4-Ios/releases/download/synapse-ota/source.json"
            }
            Text("Add the source once. Install or update Synapse in SideStore and keep the keyboard extension. Signing refreshes are still required.").font(.footnote).foregroundStyle(.secondary)
        }
        Section("Back up settings") { Backup(profile:profile) }
        HelpLinks()
    }
    @ViewBuilder private var intro:some View {
                Section {
                    HStack(spacing:14) {
                        Image("Mark").resizable().scaledToFit().frame(width:54,height:54)
                            .clipShape(RoundedRectangle(cornerRadius:13,style:.continuous))
                        VStack(alignment:.leading,spacing:3) {
                            Text("Synapse").font(.title3.bold())
                            Label("On-device typing",systemImage:"checkmark.shield").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "").font(.caption.bold()).padding(7).background(.thinMaterial,in:Capsule())
                    }
                    Label("The highlighted blue word replaces your spelling on Space. Tap your spelling to keep it, or press Backspace to undo.",systemImage:"text.badge.checkmark")
                        .font(.subheadline)
                    DisclosureGroup("Live keyboard settings") {
                        Text("Use the gear on the keyboard to apply changes immediately. This app keeps its own profile. To move changes across, copy the profile here and import it from the keyboard with Full Access.")
                        Text("The sparkles button opens manual AI editing. Only a request you approve sends text.")
                    }
                    DisclosureGroup("Add Synapse") {
                    Text("Settings → General → Keyboard → Keyboards → Add New Keyboard → Synapse. Hold the globe to switch. Try typing offline first.")

                }
                }
                Section("Playground") {
                    TextField("Type here", text:$sample,axis:.vertical).lineLimit(2...5)
                    TextField("Search field",text:$search).submitLabel(.search)
                    NavigationLink("Local typing practice and calibration"){PhysicalQAView()}
                }
    }
    @ViewBuilder private var dictionary:some View {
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
    }
    @ViewBuilder private var snippets:some View {
                Section("App snippets • tap to copy, then paste in your app") {
                    Button("Save playground text") { store.saveText(sample); clips = store.loadSnippets() }
                    Button("Capture text or image") { _=store.captureSystemPasteboardOnTap(hasFullAccess:true);clips=store.loadSnippets() }
                    ForEach(clips) { clip in
                        HStack {
                            if clip.kind == .image {
                                Button { _=store.copyImageToPasteboard(clip,hasFullAccess:true) } label: {
                                    LocalMediaPreviewTile(item:clip,store:store).frame(height:48)
                                }
                            } else { Button(clip.text ?? "") { UIPasteboard.general.string = clip.text } }
                            Spacer()
                            Button(clip.pinned ? "Unpin" : "Pin") { store.togglePin(id:clip.id); clips = store.loadSnippets() }
                            Button("Delete") { store.deleteItem(id:clip.id); clips = store.loadSnippets() }
                        }.buttonStyle(.borderless)
                    }
                    Button("Clear snippets",role:.destructive) { store.clearAll(); clips = [] }
                }
    }
}
