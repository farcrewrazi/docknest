import SwiftUI
@main struct Nest:App{
    init(){
        if CommandLine.arguments.contains("--check"){
            do{try check();exit(0)}catch{print(error);exit(1)}
        }
        if CommandLine.arguments.contains("--art"){
            let im=Group(name:"App",style:"Symbol",symbol:"square.stack.3d.up.fill").image
            try! NSBitmapImageRep(data:im.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"art.png"))
            exit(0)
        }
    }
    var body:some Scene{Window("DockNest",id:"main"){Home()}.defaultSize(width:980,height:680)}
}
