# PaginationKit

Cursor-based pagination for Swift, reduced to two small types — a page model and a loader that hides the cursor entirely.

- Swift 6 language mode, strict concurrency
- Zero dependencies (Foundation only)
- iOS 15+ / macOS 12+ / tvOS 15+ / watchOS 8+ / Linux

## Design

```swift
public struct Paginated<Item> {
	public let items: [Item]
	public let loadMore: (@Sendable () async throws -> Self)?
}
```

`Paginated` is a page of items plus an optional handle to the next one.
The handle's presence is the single source of truth for "is there more?" —
no `hasMore` flags, no page counters to keep in sync.

```swift
public final class PaginatedLoader<Item: Sendable>: Sendable {
	public init(fetch: @escaping @Sendable (_ after: Item?) async throws -> [Item])

	public func fetchFirstPage() async throws -> Paginated<Item>
}
```

`PaginatedLoader` encapsulates the cursor (the last item of the previous
page): each page's `loadMore` captures it and fetches the next page with it.
The cursor never leaves the type — consumers see only items and `loadMore`.
An empty page produces no `loadMore`, ending the pagination naturally.

## Usage

Wiring pagination for a model takes a single closure — how the next page is
fetched is entirely your call (HTTP, database, anything async):

```swift
import PaginationKit

let loader = PaginatedLoader<Order> { lastOrder in
	try await api.fetchOrders(after: lastOrder?.id)
}

var page = try await loader.fetchFirstPage()
render(page.items)

// "Load more" affordance is driven by the handle's presence:
while let loadMore = page.loadMore {
	page = try await loadMore()
	render(page.items)
}
```

In a UI, `page.loadMore == nil` means "hide the load-more cell"; a non-nil
handle is the action to invoke when the user reaches the end of the list.

## Testing

`PaginatedLoader` takes a plain closure, so stubbing pages in tests requires
no protocols or mocks:

```swift
let loader = PaginatedLoader<String> { cursor in
	cursor == nil ? ["a", "b"] : []
}
```

## License

MIT — see [LICENSE](LICENSE).
