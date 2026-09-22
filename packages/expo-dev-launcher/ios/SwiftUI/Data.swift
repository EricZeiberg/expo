import Foundation
import Network

struct DiscoveryResult {
  let metadata: DevServerMetadata
  let endpoint: NWEndpoint
}

struct UpdatesPaginationState {
  let pageSize: Int
  private(set) var offset = 0
  private(set) var hasMore = true

  init(pageSize: Int) {
    self.pageSize = pageSize
  }

  mutating func didReceivePage(itemCount: Int) {
    offset += itemCount
    hasMore = itemCount == pageSize
  }
}

struct BranchesPaginationState {
  let pageSize: Int
  private(set) var nextCursor: String?
  private(set) var hasMore = true

  init(pageSize: Int) {
    self.pageSize = pageSize
  }

  mutating func reset() {
    nextCursor = nil
    hasMore = true
  }

  mutating func didReceivePage(pageInfo: PageInfo) {
    nextCursor = pageInfo.endCursor
    hasMore = pageInfo.hasNextPage
  }
}

struct DevServer: Hashable {
  let url: String
  let description: String
  let source: String
  let slug: String?
  let bundleIdentifier: String?
  let username: String?

  static func == (lhs: Self, rhs: Self) -> Bool {
    return lhs.url == rhs.url
  }

  func hash(into hasher: inout Hasher) {
    hasher.combine(url)
  }

  static func < (lhs: Self, rhs: Self) -> Bool {
    return lhs.url < rhs.url
  }
}

struct BuildInfo {
  let appId: String
  let runtimeVersion: String
  let usesEASUpdates: Bool
  let projectUrl: String?
  let sdkVersion: String?

  init(buildInfo: [AnyHashable: Any], updatesConfig: [AnyHashable: Any]) {
    self.appId = (updatesConfig["appId"] as? String) ?? (buildInfo["appId"] as? String) ?? ""
    self.runtimeVersion = (updatesConfig["runtimeVersion"] as? String) ?? (buildInfo["runtimeVersion"] as? String) ?? ""
    self.usesEASUpdates = updatesConfig["usesEASUpdates"] as? Bool ?? false
    self.projectUrl = updatesConfig["projectUrl"] as? String
    self.sdkVersion = buildInfo["sdkVersion"] as? String
  }
}

struct RecentlyOpenedApp: Identifiable {
  let id = UUID().uuidString
  let name: String
  let url: String
  let timestamp: Date
  let isEasUpdate: Bool?
}
