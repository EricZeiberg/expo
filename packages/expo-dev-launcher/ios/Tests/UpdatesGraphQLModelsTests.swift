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
            "updateBranches": [
              {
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
            ]
          }
        }
      }
    }
    """

    let response = try JSONDecoder().decode(BranchesResponse.self, from: Data(json.utf8))
    let branch = try XCTUnwrap(response.data.app.byId.updateBranches.first)
    let update = try XCTUnwrap(branch.compatibleUpdate)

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
}
