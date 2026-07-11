//
//  HomebrewContent+Fetch.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import FifthEdition
import Foundation

extension HomebrewContent {
    private static func fetchIndex(_ path: String, urlSession: URLSession = .shared) async throws -> Data {
        let url = Self.repoUrlBase
            .appendingPathComponent("_generated")
            .appendingPathComponent(path)
        let (data, response) = try await urlSession.data(from: url)

        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            throw URLError(.badServerResponse)
        }

        return data
    }

    static func fetch(urlSession: URLSession = .shared) async throws -> [Self] {
        async let adventureBookData = fetchIndex("index-adventure-book-ids.json", urlSession: urlSession)
        async let metaData = fetchIndex("index-meta.json", urlSession: urlSession)
        async let propData = fetchIndex("index-props.json", urlSession: urlSession)
        async let sourceData = fetchIndex("index-sources.json", urlSession: urlSession)
        async let timestampData = fetchIndex("index-timestamps.json", urlSession: urlSession)

        let decoder = JSONDecoder()
        var content: [String: Self] = [:]

        let metaIndex = try await decoder.decode([String: Meta].self, from: metaData)
        let timestampIndex = try await decoder.decode([String: Timestamp].self, from: timestampData)
        for (path, timestamp) in timestampIndex {
            let filename = URL(filePath: path).lastPathComponent
            let filenameParts = filename.split(separator: "; ", maxSplits: 1)

            let meta = metaIndex[filename]

            #if FIXME
            content[path] = Self(path: path,
                                 name: meta?.name.first ?? String(filenameParts.last!),
                                 abbreviation: meta?.abbreviation.first ?? "",
                                 author: String(filenameParts.first!),
                                 status: meta?.status ?? .ready,
                                 edition: meta?.edition ?? .modern,
                                 isPartnered: meta?.isPartnered ?? false,
                                 added: timestamp.added,
                                 lastModified: timestamp.lastModified)
            #endif
        }

        #if FIXME
        let propIndex = try await decoder.decode([Meta.Entity: [String: String]].self, from: propData)
        for (entity, homebrews) in propIndex {
            for (path, _) in homebrews {
                content[path]?.entities.insert(entity)
            }
        }
        #endif

        let adventureBookIndex = try await decoder.decode([String: AdventureBook].self, from: adventureBookData)
        let sourceIndex = try await decoder.decode([String: String].self, from: sourceData)
        for adventureBook in adventureBookIndex.values {
            guard let path = sourceIndex[adventureBook.source] else { continue }
            content[path]?.adventureBooks.insert(adventureBook)
        }

        return Array(content.values)
    }
}
