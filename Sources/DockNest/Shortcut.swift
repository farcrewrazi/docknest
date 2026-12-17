import AppKit
import ImageIO
import CryptoKit

extension Store {
    // Keep previously pinned bundles intact. Each export is a snapshot of the artwork.
    func export(_ group: Group, executable: URL) throws -> URL {
        let parent = root.appendingPathComponent("Shortcuts")
        try fm.createDirectory(at: parent, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        var hash = SHA256()
        hash.update(data: try encoder.encode(group.artwork))
        let launcher = try Data(contentsOf: executable)
        hash.update(data: launcher)
        let revision = Data(hash.finalize()).base64EncodedString()
        for existing in try fm.contentsOfDirectory(at:parent,includingPropertiesForKeys:nil) {
            guard UUID(uuidString:existing.lastPathComponent) != nil else { continue }
            let candidate = existing.appendingPathComponent(group.name + ".app")
            let contents = candidate.appendingPathComponent("Contents")
            if let data = try? Data(contentsOf:contents.appendingPathComponent("Info.plist")),
               let info = try? PropertyListDecoder().decode([String:String].self,from:data),
               info["CategoryID"] == group.id.uuidString, info["DockNestRevision"] == revision,
               fm.fileExists(atPath:contents.appendingPathComponent("Resources/Category.icns").path) {
                let verify = Process()
                verify.executableURL = URL(fileURLWithPath:"/usr/bin/codesign")
                verify.arguments = ["--verify","--strict",candidate.path]
                try verify.run()
                verify.waitUntilExit()
                if verify.terminationStatus == 0 { return candidate }
            }
        }
        let directory = parent.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: directory, withIntermediateDirectories: false)
        let app = directory.appendingPathComponent(group.name + ".app")
        let contents = app.appendingPathComponent("Contents")
        do {
            for name in ["MacOS","Resources"] {
                try fm.createDirectory(at: contents.appendingPathComponent(name), withIntermediateDirectories: true)
            }
            // Finder can add FinderInfo to a DMG install. Sign a fresh executable
            // from the same bytes we hashed, leaving the installed bundle untouched.
            let target = contents.appendingPathComponent("MacOS/CategoryLauncher")
            try launcher.write(to: target, options: .withoutOverwriting)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: target.path)
            let info = ["CFBundleIdentifier":"local.docknest.category."+directory.lastPathComponent,
                        "CFBundleName":group.name, "CFBundlePackageType":"APPL",
                        "CFBundleExecutable":"CategoryLauncher", "CFBundleIconFile":"Category.icns",
                        "CFBundleVersion":"1", "DockNestRevision":revision, "CategoryID":group.id.uuidString]
            try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
                .write(to: contents.appendingPathComponent("Info.plist"))
            let url = contents.appendingPathComponent("Resources/Category.icns")
            guard let destination = CGImageDestinationCreateWithURL(url as CFURL, "com.apple.icns" as CFString, 6, nil),
                  let image = group.image.cgImage(forProposedRect: nil, context: nil, hints: nil)
            else { throw Failure("Cannot prepare category artwork.") }
            for size in [16,32,128,256,512,1024] {
                guard let context = CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:0,
                    space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)
                else { throw Failure("Cannot resize artwork.") }
                context.interpolationQuality = .high
                context.draw(image, in:CGRect(x:0,y:0,width:size,height:size))
                guard let resized = context.makeImage() else { throw Failure("Cannot resize artwork.") }
                CGImageDestinationAddImage(destination,resized,nil)
            }
            guard CGImageDestinationFinalize(destination) else { throw Failure("Cannot save category artwork.") }
            let signer = Process()
            signer.executableURL = URL(fileURLWithPath:"/usr/bin/codesign")
            signer.arguments = ["--force","--sign","-",app.path]
            let errors = Pipe()
            signer.standardError = errors
            try signer.run()
            let detail = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            signer.waitUntilExit()
            guard signer.terminationStatus == 0 else { throw Failure("Cannot sign shortcut (exit \(signer.terminationStatus)).\n\(detail)") }
            return app
        } catch {
            try? fm.removeItem(at:directory)
            throw error
        }
    }
}
