import Foundation
import NaturalLanguage

enum AdvisorHistorySearch {
    private static let stop = Set("""
    什么 怎么 为什么 如何 哪些 这个 那个 一下 一些 一个 之前 前面 刚才 以前 时候 老师 讲师 提到 提过 说过 原话
    哪句 那句 哪里 开头 开始 会议 帮我 一下子 能否 的是 我们 他们 可以 一句 几点 怎么说 继续 然后 详细 展开
    the about from what where when which that this with does have they earlier said please meeting could would were
    was why how can did and for you start beginning more explain then
    """.split(whereSeparator: { $0.isWhitespace }).map(String.init))

    static func terms(_ text: String) -> Set<String> {
        let input = text.lowercased()
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = input
        var result = Set<String>()
        tokenizer.enumerateTokens(in: input.startIndex..<input.endIndex) { range, _ in
            let word = String(input[range])
            if word.count >= 2, !stop.contains(word), word.contains(where: { $0.isLetter || $0.isNumber }) {
                result.insert(word)
                if word.count >= 3, word.unicodeScalars.allSatisfy({ $0.properties.isIdeographic }) {
                    for pair in zip(word, word.dropFirst()) { result.insert(String(pair.0) + String(pair.1)) }
                }
            }
            return true
        }
        return result
    }

    static func indices(question: String, lines: [TranscriptLine], before end: Int, previousQuestion: String? = nil) -> [Int] {
        let query = question.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard end > 0, !query.isEmpty else { return [] }
        let opening = ["开头","一开始","最开始","刚开场","at the start","beginning","冒頭","처음"].contains { query.contains($0) }
        if opening {
            let until = lines[0].t + 120
            return Array((0..<end).prefix(while: { lines[$0].t <= until }).prefix(16))
        }
        let nowOnly = ["刚才","刚刚","just now","直前","방금"].contains { query.contains($0) }
        var words = terms(query)
        if words.isEmpty, !nowOnly, let previousQuestion { words = terms(previousQuestion) }
        guard !words.isEmpty else { return [] }
        let hits = lines.map { line in
            let text = line.shown
            return words.filter { text.localizedCaseInsensitiveContains($0) }
        }
        var frequency = [String: Int]()
        for match in hits { for word in match { frequency[word, default: 0] += 1 } }
        let scores = hits.map { match in
            match.reduce(0.0) { sum, word in
                sum + log(1 + Double(lines.count) / Double(1 + frequency[word, default: 0])) * Double(min(word.count, 5))
            }
        }
        let strongest = scores.max() ?? 0
        let recent = scores.dropFirst(end).max() ?? 0
        guard strongest > 0, !nowOnly || recent == 0 else { return [] }
        let cutoff = max(3, strongest * 0.45)
        let candidates = (0..<end).filter { scores[$0] >= cutoff }.sorted {
            scores[$0] == scores[$1] ? $0 < $1 : scores[$0] > scores[$1]
        }
        var chosen = Set<Int>()
        var passages = 0
        for index in candidates where !chosen.contains(index) {
            for i in max(0, index - 1)...min(end - 1, index + 1) { chosen.insert(i) }
            passages += 1
            if passages == 3 { break }
        }
        return chosen.sorted()
    }
}
