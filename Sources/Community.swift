import Foundation

func tr(_ english: String, _ azerbaijani: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("az") == true ? azerbaijani : english
}

enum GuardMode: String, CaseIterable {
    case manual, immediate, contact

    var title: String {
        switch self {
        case .manual: tr("Manual", "Əl ilə")
        case .immediate: tr("Immediate", "Dərhal")
        case .contact: tr("On contact", "İlk toxunuşda")
        }
    }

    var detail: String {
        switch self {
        case .manual: tr("Only cover when I ask.", "Yalnız özüm seçəndə ört.")
        case .immediate: tr("Close the gate when protection starts.", "Mühafizə başlayan kimi qapını bağla.")
        case .contact: tr("Keep the screen visible and intercept the first input.", "Ekran görünsün, ilk toxunuşu Alabaş tutsun.")
        }
    }
}

enum Greeting: String, CaseIterable {
    case lunch, typing, paw, commit, quiet, custom

    var text: String {
        switch self {
        case .lunch: tr("Free lunch? Nice try.", "Qonaqlıq təxirə düşdü.")
        case .typing: tr("Someone is typing… Not today.", "Yazır… Yox, daha yazmır.")
        case .paw: tr("Paws off the keyboard.", "Pəncəni klaviaturadan çək.")
        case .commit: tr("Push rejected. Dog review required.", "Push alınmadı. Alabaş təsdiqləməlidir.")
        case .quiet: tr("Back soon. I'm on watch.", "Bir azdan qayıdacaq. Keşik məndədir.")
        case .custom: tr("Write your own…", "Öz mesajını yaz…")
        }
    }

    func display(custom: String) -> String {
        guard self == .custom else { return text }
        let line = custom.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return line.isEmpty ? Self.quiet.text : String(line.prefix(70))
    }
}

struct Release {
    static let repository = "Alilock/alabash"
    static let page = URL(string: "https://github.com/\(repository)/releases/latest")!
    static let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    let tag: String

    func newerVersion(than current: String) throws -> String? {
        let version = String(tag.dropFirst(tag.hasPrefix("v") ? 1 : 0))
        guard version.wholeMatch(of: #/[0-9]+\.[0-9]+\.[0-9]+/#) != nil else {
            throw URLError(.cannotParseResponse)
        }
        return version.compare(current, options: .numeric) == .orderedDescending ? version : nil
    }

    static func latest(than current: String = Release.current) async throws -> String? {
        // GitHub redirects the public latest page to the release tag, even for HEAD.
        var request = URLRequest(url: page, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.httpMethod = "HEAD"
        request.httpShouldHandleCookies = false
        let (_, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let url = response.url, url.scheme == "https", url.host == page.host,
              url.deletingLastPathComponent().path == "/\(repository)/releases/tag" else {
            throw URLError(.badServerResponse)
        }
        return try Release(tag: url.lastPathComponent).newerVersion(than: current)
    }
}
