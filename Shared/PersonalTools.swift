import SwiftUI
import UIKit

struct PersonalTools:View {
    @ObservedObject var profile:LocalProfile
    let access:Bool
    var insert:((String)->Void)? = nil
    @State private var code=""
    @State private var phrase=""
    @State private var values=UserDefaults.standard.dictionary(forKey:"personal.fields") as? [String:String] ?? [:]
    @State private var notice=""
    private func use(_ value:String) {
        if let insert { insert(value) }
        else {
            UIPasteboard.general.setItems([["public.utf8-plain-text":value]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(60)])
            notice="Copied locally for one minute."
        }
    }
    @ViewBuilder private func field(_ title:String,_ binding:Binding<String>) -> some View {
        if insert==nil {
            TextField(title,text:binding).textInputAutocapitalization(.never).autocorrectionDisabled()
        } else if access {
            HStack {
                Text(binding.wrappedValue.isEmpty ? title : binding.wrappedValue).lineLimit(2)
                Spacer()
                PasteButton(payloadType:String.self) { items in binding.wrappedValue=String((items.first ?? "").prefix(256)) }
            }
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:10) {
            Text("Shortcuts").font(.headline)
            Text("Type the exact 2–28 letter shortcut followed by Space. Profile transfers include shortcuts. Never save secrets.").font(.caption)
            if access || insert==nil {
                field("Short form",$code)
                field("Expanded phrase",$phrase)
                Button("Save shortcut") {
                    var items=profile.value.shortcuts ?? [:]
                    items[code]=phrase
                    profile.value.shortcuts=items; code="";phrase=""
                }.disabled(!Profile.allowed(code) || phrase.isEmpty || phrase.count>256 || ((profile.value.shortcuts?.count ?? 0)>=100 && profile.value.shortcuts?[code]==nil))
            } else { Text("Enable Full Access to paste new entries. Saved items work offline.") }
            ForEach((profile.value.shortcuts ?? [:]).keys.sorted(),id:\.self) { k in
                let v=profile.value.shortcuts?[k] ?? ""
                HStack {
                    Button(k+" → "+v){use(v)}
                    Spacer()
                    Button("Edit"){code=k;phrase=v}.disabled(!access && insert != nil)
                    Button("Delete",role:.destructive){profile.value.shortcuts?[k]=nil}
                }
            }
            Divider()
            Text("My info").font(.headline)
            Text("Saved locally in this app or keyboard only. Tap a saved entry to copy in the app or insert on the keyboard.").font(.caption)
            ForEach(["Email","Phone","Address"],id:\.self) { name in
                field(name,Binding(get:{values[name] ?? ""},set:{ values[name]=String($0.prefix(256)) }))
                if let value=values[name],!value.isEmpty {
                    HStack {
                        Button((insert==nil ? "Copy " : "Insert ")+name){use(value)}
                        Spacer()
                        Button("Delete",role:.destructive){values[name]=nil}
                    }
                }
            }
            Text(notice).font(.caption)
        }.buttonStyle(.bordered).onChange(of:values){ _,v in UserDefaults.standard.set(v,forKey:"personal.fields") }
    }
}
