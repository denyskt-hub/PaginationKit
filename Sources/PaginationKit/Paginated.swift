//
//  Paginated.swift
//  PaginationKit
//

import Foundation

/// A page of items with an optional handle to load the next one.
///
/// `loadMore` is `nil` when there are no further pages — consumers can use
/// its presence to decide whether to render a "load more" affordance.
public struct Paginated<Item> {
	public typealias LoadMore = @Sendable () async throws -> Self

	public let items: [Item]
	public let loadMore: LoadMore?

	public init(items: [Item], loadMore: LoadMore? = nil) {
		self.items = items
		self.loadMore = loadMore
	}
}

extension Paginated: Sendable where Item: Sendable {}
