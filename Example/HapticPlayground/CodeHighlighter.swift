import SwiftUI

/// Colors HapticKit DSL source like Xcode's dark theme: types, members, numbers, strings and labels.
enum CodeHighlighter {
    static let typeNames: Set<String> = ["HapticPattern", "Tap", "Pause", "Rumble", "Repeat", "HapticCurvePoint"]

    static func highlight(_ code: String) -> AttributedString {
        var result = AttributedString()
        let characters = Array(code)
        var index = 0

        func append(_ text: String, _ color: Color) {
            var piece = AttributedString(text)
            piece.foregroundColor = color
            result += piece
        }

        while index < characters.count {
            let character = characters[index]
            if character == "\"" {
                var end = index + 1
                while end < characters.count, characters[end] != "\"" {
                    end += characters[end] == "\\" ? 2 : 1
                }
                end = min(end + 1, characters.count)
                append(String(characters[index..<end]), Color(red: 0.99, green: 0.42, blue: 0.36))
                index = end
            } else if character.isNumber {
                var end = index
                while end < characters.count, characters[end].isNumber || (characters[end] == "." && end + 1 < characters.count && characters[end + 1].isNumber) {
                    end += 1
                }
                append(String(characters[index..<end]), Color(red: 0.82, green: 0.75, blue: 0.47))
                index = end
            } else if character.isLetter {
                var end = index
                while end < characters.count, characters[end].isLetter || characters[end].isNumber {
                    end += 1
                }
                let word = String(characters[index..<end])
                let isMember = index > 0 && characters[index - 1] == "."
                let isLabel = end < characters.count && characters[end] == ":"
                let color: Color
                if typeNames.contains(word) {
                    color = Color(red: 0.36, green: 0.85, blue: 0.84)
                } else if isMember {
                    color = Color(red: 0.69, green: 0.55, blue: 1)
                } else if isLabel {
                    color = Color(white: 0.62)
                } else {
                    color = .primary
                }
                append(word, color)
                index = end
            } else {
                append(String(character), Color(white: 0.85))
                index += 1
            }
        }
        return result
    }
}
