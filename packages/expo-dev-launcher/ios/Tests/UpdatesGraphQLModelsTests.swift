// Copyright 2015-present 650 Industries. All rights reserved.

import XCTest

@testable import EXDevLauncher

class UpdatesGraphQLModelsTests: XCTestCase {
  func testDecodesCompatibleUpdatePreview() throws {
    let json = """
    {
      "data": {
        "app": {
          "byId": {
            "branchesPaginated": {
              "edges": [
                {
                  "node": {
                    "id": "branch-id",
                    "name": "production",
                    "compatibleUpdates": [
                      {
                        "id": "update-id",
                        "message": "Release 1",
                        "runtimeVersion": "1.0.0",
                        "createdAt": "2026-09-21T12:00:00.000Z",
                        "manifestPermalink": "https://u.expo.dev/update-id"
                      }
                    ]
                  }
                }
              ],
              "pageInfo": {
                "hasNextPage": true,
                "endCursor": "next-cursor"
              }
            }
          }
        }
      }
    }
    """

    let response = try JSONDecoder().decode(BranchesPaginatedResponse.self, from: Data(json.utf8))
    let page = response.data.app.byId.branchesPaginated
    let branch = try XCTUnwrap(page.edges.first?.node)
    let update = try XCTUnwrap(branch.compatibleUpdate)

    XCTAssertTrue(page.pageInfo.hasNextPage)
    XCTAssertEqual(page.pageInfo.endCursor, "next-cursor")
    XCTAssertEqual(branch.id, "branch-id")
    XCTAssertEqual(branch.name, "production")
    XCTAssertEqual(update.id, "update-id")
    XCTAssertEqual(update.message, "Release 1")
    XCTAssertEqual(update.runtimeVersion, "1.0.0")
    XCTAssertEqual(update.createdAt, "2026-09-21T12:00:00.000Z")
    XCTAssertEqual(update.manifestPermalink, "https://u.expo.dev/update-id")
  }

  func testPaginationTracksOffsetAndRemainingPages() {
    var pagination = UpdatesPaginationState(pageSize: 50)

    pagination.didReceivePage(itemCount: 50)

    XCTAssertEqual(pagination.offset, 50)
    XCTAssertTrue(pagination.hasMore)

    pagination.didReceivePage(itemCount: 3)

    XCTAssertEqual(pagination.offset, 53)
    XCTAssertFalse(pagination.hasMore)
  }

  func testBranchPaginationTracksCursorAndResetsForSearch() {
    var pagination = BranchesPaginationState(pageSize: 25)

    pagination.didReceivePage(pageInfo: PageInfo(hasNextPage: true, endCursor: "next-cursor"))

    XCTAssertEqual(pagination.nextCursor, "next-cursor")
    XCTAssertTrue(pagination.hasMore)

    pagination.reset()

    XCTAssertNil(pagination.nextCursor)
    XCTAssertTrue(pagination.hasMore)
  }
}
