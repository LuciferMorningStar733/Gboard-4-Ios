import PhotosUI
import SwiftUI

struct PhotoLayout:View {
    @ObservedObject var profile:LocalProfile
    @State private var pick:PhotosPickerItem?
    @State private var photo:UIImage?
    @State private var marks=[CGPoint]()
    @State private var fit:ImportedGeometry?
    @State private var notice=""
    @StateObject private var preview=LocalProfile(UserDefaults(suiteName:"GlassBoard.Preview")!)
    let names=["Q","P","A","Z","Space"]
    var body:some View {
        ScrollView {
            VStack(spacing:14) {
                PhotosPicker(selection:$pick,matching:.images) {Label("Choose screenshot",systemImage:"photo")}.buttonStyle(.bordered)
                Text("Crop to the full width of a portrait QWERTY keyboard. Leave both side edges intact. Only measurements are saved.").font(.footnote)
                if let photo {
                    Text(marks.count<5 ? "Tap the centre of "+names[marks.count] : "Check the alignment").font(.headline)
                    Image(uiImage:photo).resizable().scaledToFit().overlay {
                        GeometryReader { g in
                            ZStack {
                                Color.clear.contentShape(Rectangle()).onTapGesture { point in
                                    guard marks.count<5,g.size.width>0 else {return}
                                    marks.append(CGPoint(x:point.x/g.size.width,y:point.y/g.size.width))
                                    notice=""
                                    if marks.count==5 {
                                        fit=ImportedGeometry.measure(marks)
                                        if let fit {preview.value=Profile();preview.value.fit(fit)}
                                        else {notice="Check the five centres. Use a full-width, unskewed screenshot."}
                                    }
                                }
                                ForEach(marks.indices,id:\.self){i in
                                    Circle().stroke(.orange,lineWidth:2).frame(width:17,height:17)
                                        .position(x:marks[i].x*g.size.width,y:marks[i].y*g.size.width).allowsHitTesting(false)
                                }
                            }
                        }
                    }
                    HStack {
                        Button("Undo mark"){_ = marks.popLast();fit=nil;notice=""}.disabled(marks.isEmpty)
                        Button("Start over"){marks=[];fit=nil;notice=""}
                    }
                }
                if let value=fit {
                    BoardPreview(profile:preview)
                    Text("Height \(Int(value.height)) pt • adjust key gap")
                    Slider(value:Binding(get:{Double(value.gap)},set:{ x in
                        var update=value;update.gap=CGFloat(x);fit=update;preview.value.fit(update)
                    }),in:0.006...0.015)
                    Text("Replaces letter positions and height. Leaves your dictionary, tools and other pages alone.").font(.footnote)
                    Button("Apply and copy measurements"){
                        profile.value.fit(value)
                        UIPasteboard.general.setItems([["public.utf8-plain-text":value.code]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(120)])
                        notice="Open the keyboard gear and tap Import profile within two minutes. Transfer requires Full Access."
                    }.buttonStyle(.borderedProminent)
                }
                Text(notice).font(.footnote)
            }.padding()
        }.navigationTitle("Match a keyboard").navigationBarTitleDisplayMode(.inline)
        .task(id:pick){
            photo=nil;marks=[];fit=nil;notice=""
            guard let pick else {return}
            guard let data=try? await pick.loadTransferable(type:Data.self),let loaded=UIImage(data:data) else {notice="Unable to open this image.";return}
            if !Task.isCancelled {photo=loaded}
        }
    }
}
