import SwiftUI

struct ChatImageThumbnail: View {
    let attachment: ChatImageAttachment
    
    @ScaledMetric private var size = 72
    
    var body: some View {
        ZStack {
            Color.black
            
            if let image = attachment.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            } else {
                ProgressView()
                    .tint(.white)
                    .transition(.opacity)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: 12))
        .animation(.easeInOut, value: attachment.image == nil)
        .accessibilityElement()
        .accessibilityLabel(attachment.image == nil ? Text("Loading photo") : Text("Attached photo"))
    }
}
