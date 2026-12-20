import Foundation
import ChitChat
import FoundationModels

@available(iOS 26, *)
struct ChatMessage: Identifiable, Codable {
    var id = UUID()
    let role: ChatMessageRole
    var name: String?
    var text: String
    var targetText: String
    var attachments: [ChatImageAttachment] = []
    var response: ChatAssistantResponse?
    
    var isFullyRevealed: Bool {
        text == targetText
    }
    
    var showsStartNewChatAction: Bool {
        isFullyRevealed && role == .assistant && targetText == "Exceeded model context window size"
    }
    
    init(userText: String, attachments: [ChatImageAttachment] = []) {
        self.attachments = attachments
        role = .user
        name = nil
        text = userText
        targetText = userText
        response = nil
    }
    
    init(assistantText: String, name: String? = nil) {
        role = .assistant
        self.name = name
        text = assistantText
        targetText = assistantText
        response = nil
    }
    
    init(response: ChatAssistantResponse, name: String? = nil) {
        role = .assistant
        self.name = name
        text = response.outputText
        targetText = response.outputText
        self.response = response
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, isUser, name, text, attachments, response
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        role = try container.decode(Bool.self, forKey: .isUser) ? .user : .assistant
        name = try container.decodeIfPresent(String.self, forKey: .name)
        text = try container.decode(String.self, forKey: .text)
        targetText = text
        
        let imageData = try container.decodeIfPresent([Data].self, forKey: .attachments) ?? []
        attachments = imageData.compactMap(ChatImageAttachment.init(data:))
        
        if let responseJSON = try container.decodeIfPresent(String.self, forKey: .response) {
            response = try? ChatAssistantResponse(GeneratedContent(json: responseJSON))
        }
    }
    
    /// Saves the full target text so an interrupted typing animation is not persisted half-finished
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(role == .user, forKey: .isUser)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encode(targetText, forKey: .text)
        
        if !attachments.isEmpty {
            try container.encode(attachments.compactMap(\.jpegData), forKey: .attachments)
        }
        
        try container.encodeIfPresent(response?.generatedContent.jsonString, forKey: .response)
    }
}
