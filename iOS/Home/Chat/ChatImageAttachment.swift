import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ChatImageAttachment: Identifiable {
    let id = UUID()
    /// nil while the picked photo is still loading
    var image: CGImage?
    
    /// A placeholder shown while a picked photo loads
    init() {}
    
    init?(data: Data) {
        guard let image = Self.makeImage(from: data) else {
            return nil
        }
        
        self.image = image
    }
    
    static func makeImage(from data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }
        
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1536
        ] as CFDictionary)
    }
    
    var jpegData: Data? {
        guard let image else {
            return nil
        }
        
        let data = NSMutableData()
        
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        
        return data as Data
    }
}
