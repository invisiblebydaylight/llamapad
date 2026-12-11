import Foundation

struct ParsedMessage {
    let thinkingContent: String?
    let responseContent: String
    
    // Some templates use end markers that aren't marked as EOG because there's still
    // another EOG token that comes after this. To fight that, we create a list of
    // additional end markers to purge.
    static let endMarkers: [String] = ["<|end_message|>"]
    
    static func parse(_ content: String) -> ParsedMessage {
        for pattern in ThinkingPattern.all {
            guard let openingRange = content.range(
                of: pattern.opening,
                options: .caseInsensitive
            ) else { continue }
            
            // Check for complete block
            if let closingRange = content.range(
                of: pattern.closing,
                options: .caseInsensitive,
                range: openingRange.upperBound..<content.endIndex
            ) {
                let thinking = String(content[openingRange.upperBound..<closingRange.lowerBound])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                // Remove exactly one tagged block instead of stripping all occurrences
                var response = content
                response.replaceSubrange(openingRange.lowerBound..<closingRange.upperBound, with: "")
                
                // Strip the end markers out
                let cleaned = stripEndMarkers(response).trimmingCharacters(in: .whitespacesAndNewlines)
                
                return ParsedMessage(
                    thinkingContent: thinking.isEmpty ? nil : thinking,
                    responseContent: cleaned
                )
            }
            
            // Handle incomplete block (streaming)
            let thinking = String(content[openingRange.upperBound...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return ParsedMessage(
                thinkingContent: thinking.isEmpty ? nil : thinking,
                responseContent: ""
            )
        }
        return ParsedMessage(thinkingContent: nil, responseContent: content)
    }
    
    private static func stripEndMarkers(_ text: String) -> String {
        var out = text
        for marker in endMarkers where !marker.isEmpty {
            out = out.replacingOccurrences(of: marker, with: "")
        }
        return out
    }
}
