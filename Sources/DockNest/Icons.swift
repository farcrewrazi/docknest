import SwiftUI
extension NSColor{
    convenience init(hex:String){
        let v=Int(hex.dropFirst(),radix:16) ?? 0
        self.init(srgbRed:CGFloat(v>>16)/255,green:CGFloat(v>>8&255)/255,blue:CGFloat(v&255)/255,alpha:1)
    }
    var hex:String{
        let c=usingColorSpace(.sRGB) ?? .black
        return String(format:"#%02X%02X%02X",Int(c.redComponent*255),Int(c.greenComponent*255),Int(c.blueComponent*255))
    }
}
struct Artwork: Hashable, Encodable {
    let style, symbol, color: String
    let art: Data?
    let paths: [String]
}
private final class PreviewKey: NSObject {
    let artwork: Artwork
    init(_ artwork: Artwork) { self.artwork = artwork }
    override var hash: Int { artwork.hashValue }
    override func isEqual(_ object: Any?) -> Bool { artwork == (object as? PreviewKey)?.artwork }
}
private let previews = NSCache<PreviewKey,NSImage>()
private let appIcons = NSCache<NSString,NSImage>()
func appIcon(_ path:String)->NSImage {
    if let icon = appIcons.object(forKey:path as NSString) { return icon }
    let icon = ws.icon(forFile:path)
    appIcons.countLimit = 300
    appIcons.setObject(icon,forKey:path as NSString)
    return icon
}
extension Group{
    var artwork:Artwork {
        Artwork(style:style,symbol:symbol,color:color,art:style=="Custom" ? art:nil,
                paths:style=="Mosaic" ? apps.prefix(4).map{$0.path}:[])
    }
    var preview:NSImage {
        let key = PreviewKey(artwork)
        if let cached = previews.object(forKey:key) { return cached }
        let result = image
        previews.countLimit = 24
        previews.setObject(result,forKey:key)
        return result
    }
    var image:NSImage{
        if style=="Custom",let art,let i=NSImage(data:art){return i}
        let im=NSImage(size:NSSize(width:512,height:512))
        im.lockFocus()
        let color=NSColor(hex:color)
        let shape=NSBezierPath(roundedRect:NSRect(x:26,y:26,width:460,height:460),xRadius:106,yRadius:106)
        NSGradient(starting:color.blended(withFraction:0.28,of:.white)!,ending:color)!.draw(in:shape,angle:-90)
        if style=="Mosaic" && !apps.isEmpty{
            for (i,a) in apps.prefix(4).enumerated(){
                ws.icon(forFile:a.path).draw(in:NSRect(x:52+204*(i%2),y:256-204*(i/2),width:204,height:204))
            }
        }else if let icon=NSImage(systemSymbolName:symbol,accessibilityDescription:nil)?.withSymbolConfiguration(.init(paletteColors:[.white])){
            let scale=288/max(icon.size.width,icon.size.height)
            let w=icon.size.width*scale,h=icon.size.height*scale
            icon.draw(in:NSRect(x:256-w/2,y:256-h/2,width:w,height:h))
        }
        im.unlockFocus();return im
    }
}
