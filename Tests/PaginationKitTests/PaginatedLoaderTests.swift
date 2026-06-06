//
//  PaginatedLoaderTests.swift
//  PaginationKit
//

import Testing
import Foundation
import PaginationKit

struct PaginatedLoaderTests {
	@Test func init_doesNotFetch() {
		let (_, fetcher) = makeSUT()

		#expect(fetcher.cursors.isEmpty)
	}

	@Test func fetchFirstPage_fetchesWithNilCursor() async throws {
		let (sut, fetcher) = makeSUT(.success([]))

		_ = try await sut.fetchFirstPage()

		#expect(fetcher.cursors.count == 1)
		#expect(fetcher.cursors.first! == nil)
	}

	@Test func fetchFirstPage_deliversItems() async throws {
		let items = ["a", "b", "c"]
		let (sut, _) = makeSUT(.success(items))

		let page = try await sut.fetchFirstPage()

		#expect(page.items == items)
	}

	@Test func fetchFirstPage_deliversErrorOnFetchError() async throws {
		let fetchError = anyError()
		let (sut, _) = makeSUT(.failure(fetchError))

		await #expect(throws: fetchError) {
			try await sut.fetchFirstPage()
		}
	}

	@Test func fetchFirstPage_hasNoLoadMoreOnEmptyPage() async throws {
		let (sut, _) = makeSUT(.success([]))

		let page = try await sut.fetchFirstPage()

		#expect(page.loadMore == nil, "Expect no load more for an empty page")
	}

	@Test func fetchFirstPage_hasLoadMoreOnNonEmptyPage() async throws {
		let (sut, _) = makeSUT(.success(["a"]))

		let page = try await sut.fetchFirstPage()

		#expect(page.loadMore != nil, "Expect load more for a non-empty page")
	}

	@Test func loadMore_fetchesWithLastItemAsCursor() async throws {
		let (sut, fetcher) = makeSUT(.success(["a", "b", "c"]), .success([]))

		let firstPage = try await sut.fetchFirstPage()
		_ = try await loadMore(firstPage)

		#expect(fetcher.cursors.count == 2)
		#expect(fetcher.cursors.last == "c")
	}

	@Test func loadMore_deliversNextPageItems() async throws {
		let (sut, _) = makeSUT(.success(["a", "b"]), .success(["c"]))

		let firstPage = try await sut.fetchFirstPage()
		let nextPage = try await loadMore(firstPage)

		#expect(nextPage.items == ["c"])
	}

	@Test func loadMore_deliversErrorOnFetchError() async throws {
		let fetchError = anyError()
		let (sut, _) = makeSUT(.success(["a"]), .failure(fetchError))

		let firstPage = try await sut.fetchFirstPage()

		await #expect(throws: fetchError) {
			try await self.loadMore(firstPage)
		}
	}

	@Test func loadMore_hasNoLoadMoreOnEmptyNextPage() async throws {
		let (sut, _) = makeSUT(.success(["a"]), .success([]))

		let firstPage = try await sut.fetchFirstPage()
		let nextPage = try await loadMore(firstPage)

		#expect(nextPage.loadMore == nil, "Expect no load more for an empty next page")
	}

	@Test func loadMore_keepsPaginatingWhilePagesAreNonEmpty() async throws {
		let (sut, fetcher) = makeSUT(.success(["a", "b"]), .success(["c"]), .success([]))

		let firstPage = try await sut.fetchFirstPage()
		let secondPage = try await loadMore(firstPage)
		let thirdPage = try await loadMore(secondPage)

		#expect(fetcher.cursors == [nil, "b", "c"])
		#expect(thirdPage.items.isEmpty)
		#expect(thirdPage.loadMore == nil, "Expect pagination to end on an empty page")
	}

	// MARK: - Helpers

	private func makeSUT(
		_ results: Result<[String], TestError>...
	) -> (sut: PaginatedLoader<String>, fetcher: FetchStub) {
		let fetcher = FetchStub(results)
		let sut = PaginatedLoader<String> { cursor in
			try fetcher.fetch(cursor)
		}
		return (sut, fetcher)
	}

	private func loadMore(_ page: Paginated<String>) async throws -> Paginated<String> {
		let loadMore = try #require(page.loadMore, "Expect page to have load more")
		return try await loadMore()
	}

	private func anyError() -> TestError {
		TestError(id: 1)
	}
}

private struct TestError: Error, Equatable {
	let id: Int
}

/// Records every received cursor and replays queued results — one per fetch.
private final class FetchStub: @unchecked Sendable {
	private let lock = NSLock()
	private var results: [Result<[String], TestError>]
	private var recordedCursors = [String?]()

	var cursors: [String?] {
		lock.lock()
		defer { lock.unlock() }
		return recordedCursors
	}

	init(_ results: [Result<[String], TestError>]) {
		self.results = results
	}

	func fetch(_ cursor: String?) throws -> [String] {
		lock.lock()
		defer { lock.unlock() }
		recordedCursors.append(cursor)
		precondition(!results.isEmpty, "Fetched more pages than stubbed results")
		return try results.removeFirst().get()
	}
}
