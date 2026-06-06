//
//  PaginatedLoader.swift
//  PaginationKit
//

import Foundation

/// Encapsulates cursor-based pagination over any item type.
///
/// The cursor (the last item of the previous page) never leaves this type:
/// each page's `loadMore` closure captures it and fetches the next page with
/// it. An empty page produces no `loadMore`.
public final class PaginatedLoader<Item: Sendable>: Sendable {
	public typealias Fetch = @Sendable (_ after: Item?) async throws -> [Item]

	private let fetch: Fetch

	public init(fetch: @escaping Fetch) {
		self.fetch = fetch
	}

	public func fetchFirstPage() async throws -> Paginated<Item> {
		try await fetchPage(after: nil)
	}

	private func fetchPage(after cursor: Item?) async throws -> Paginated<Item> {
		makePage(try await fetch(cursor))
	}

	private func makePage(_ items: [Item]) -> Paginated<Item> {
		guard let last = items.last else {
			return Paginated(items: items)
		}

		return Paginated(items: items) {
			try await self.fetchPage(after: last)
		}
	}
}
