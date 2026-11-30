import Foundation
import PothosKit

struct BookSearchResult: Identifiable, Hashable {
    let id: String
    let title: String
    let author: String
    let year: Int?
    /// Only set when looked up by ISBN (never guessed from other editions).
    let isbn: String?
    let pages: Int?
    let pagesApproximate: Bool
    let coverURL: URL?
    let language: String?
}

/// Optional metadata lookup via the public Open Library API.
/// Privacy: only the search term / ISBN is transmitted – never reading
/// habits, notes or any other personal data (see PRIVACY.md).
enum BookSearchService {
    enum SearchError: LocalizedError {
        case invalidISBN, network(String), notFound
        var errorDescription: String? {
            switch self {
            case .invalidISBN: return String(localized: "Ungültige ISBN (10 oder 13 Stellen).")
            case .network(let m): return String(localized: "Netzwerkfehler: \(m)")
            case .notFound: return String(localized: "Kein Buch gefunden.")
            }
        }
    }

    private struct SearchResponse: Decodable {
        struct Doc: Decodable {
            let key: String?
            let title: String?
            let author_name: [String]?
            let first_publish_year: Int?
            let number_of_pages_median: Int?
            let cover_i: Int?
            let language: [String]?
        }
        let docs: [Doc]
    }

    private struct Edition: Decodable {
        let title: String?
        let number_of_pages: Int?
        let publish_date: String?
        let covers: [Int]?
    }

    private static var session: URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.httpAdditionalHeaders = ["User-Agent": "PothosPersonalApp/1.0"]
        return URLSession(configuration: config)
    }

    static func normalizeISBN(_ raw: String) -> String? {
        let cleaned = raw.uppercased().filter { $0.isNumber || $0 == "X" }
        return (cleaned.count == 10 || cleaned.count == 13) ? cleaned : nil
    }

    static func search(_ query: String) async throws -> [BookSearchResult] {
        if let isbn = normalizeISBN(query), query.filter(\.isLetter).count <= 1 {
            return try await lookup(isbn: isbn).map { [$0] } ?? []
        }
        var components = URLComponents(string: "https://openlibrary.org/search.json")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "fields", value: "key,title,author_name,first_publish_year,number_of_pages_median,cover_i,language"),
            URLQueryItem(name: "limit", value: "20")
        ]
        let response: SearchResponse = try await fetch(components.url!)
        return response.docs.compactMap { doc in
            guard let title = doc.title else { return nil }
            return BookSearchResult(id: doc.key ?? UUID().uuidString, title: title, author: (doc.author_name ?? []).prefix(2).joined(separator: ", "),
                                    year: doc.first_publish_year, isbn: nil, pages: doc.number_of_pages_median, pagesApproximate: true,
                                    coverURL: doc.cover_i.flatMap { URL(string: "https://covers.openlibrary.org/b/id/\($0)-L.jpg") },
                                    language: doc.language?.first)
        }
    }

    static func lookup(isbn raw: String) async throws -> BookSearchResult? {
        guard let isbn = normalizeISBN(raw) else { throw SearchError.invalidISBN }
        var components = URLComponents(string: "https://openlibrary.org/search.json")!
        components.queryItems = [
            URLQueryItem(name: "isbn", value: isbn),
            URLQueryItem(name: "fields", value: "key,title,author_name,first_publish_year,cover_i,language")
        ]
        let search: SearchResponse = try await fetch(components.url!)
        let edition: Edition? = try? await fetch(URL(string: "https://openlibrary.org/isbn/\(isbn).json")!)
        guard let doc = search.docs.first ?? (edition != nil ? SearchResponse.Doc(key: nil, title: edition?.title, author_name: nil, first_publish_year: nil, number_of_pages_median: nil, cover_i: nil, language: nil) : nil),
              let title = edition?.title ?? doc.title else { return nil }
        let editionYear = edition?.publish_date.flatMap { s in Int(s.filter(\.isNumber).suffix(4)) }
        let cover = edition?.covers?.first(where: { $0 > 0 }) ?? doc.cover_i
        return BookSearchResult(id: isbn, title: title, author: (doc.author_name ?? []).prefix(2).joined(separator: ", "),
                                year: editionYear ?? doc.first_publish_year, isbn: isbn, pages: edition?.number_of_pages, pagesApproximate: false,
                                coverURL: cover.flatMap { URL(string: "https://covers.openlibrary.org/b/id/\($0)-L.jpg") }
                                    ?? URL(string: "https://covers.openlibrary.org/b/isbn/\(isbn)-L.jpg?default=false"),
                                language: doc.language?.first)
    }

    static func downloadCover(_ url: URL) async -> Data? {
        guard let result = try? await session.data(from: url) else { return nil }
        let data = result.0
        guard let http = result.1 as? HTTPURLResponse, http.statusCode == 200, data.count > 1000 else { return nil }
        return data
    }

    private static func fetch<T: Decodable>(_ url: URL) async throws -> T {
        do {
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse, http.statusCode == 404 { throw SearchError.notFound }
            return try JSONDecoder().decode(T.self, from: data)
        } catch let error as SearchError {
            throw error
        } catch {
            throw SearchError.network(error.localizedDescription)
        }
    }
}
