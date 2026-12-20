import SwiftUI

struct ChatImageStrip: View {
    let attachments: [ChatImageAttachment]
    var onRemove: ((UUID) -> Void)?
    
    var body: some View {
        ScrollView(.horizontal) {
            HStack {
                ForEach(attachments) { attachment in
                    ChatImageThumbnail(attachment: attachment)
                        .overlay(alignment: .topTrailing) {
                            if let onRemove {
                                Button("Remove image", systemImage: "xmark.circle.fill") {
                                    onRemove(attachment.id)
                                }
                                .labelStyle(.iconOnly)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, .black.opacity(0.6))
                                .padding(.leading)
                                .padding(.bottom)
                            }
                        }
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut, value: attachments.map(\.id))
        }
        .scrollIndicators(.hidden)
    }
}
