import SwiftUI

struct BranchesListView: View {
  @EnvironmentObject var viewModel: DevLauncherViewModel
  @State private var branches: [Branch] = []
  @State private var isLoadingInitial = false
  @State private var isLoadingMore = false
  @State private var errorMessage: String?
  @State private var pagination = BranchesPaginationState(pageSize: 25)
  @State private var isSearchPresented = false
  @State private var searchText = ""

  private var searchTerm: String? {
    let trimmedSearchText = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmedSearchText.isEmpty ? nil : trimmedSearchText
  }

  var body: some View {
    GeometryReader { geometry in
      ScrollView {
        VStack(alignment: .leading, spacing: 12) {
          listHeader

          if isLoadingInitial {
            loading
          } else if let message = errorMessage, branches.isEmpty {
            errorView(message: message)
          } else if branches.isEmpty {
            emptyBranches
              .frame(
                maxWidth: .infinity,
                minHeight: geometry.size.height - (isSearchPresented ? 88 : 32),
                alignment: .center
              )
          } else {
            LazyVStack(spacing: 8) {
              ForEach(Array(branches.enumerated()), id: \.element.id) { index, branch in
                NavigationLink {
                  BranchDetailsView(branchName: branch.name)
                    .environmentObject(viewModel)
                } label: {
                  branchCard(branch)
                }
                .buttonStyle(.plain)
                .onAppear {
                  if index >= branches.count - 5 {
                    loadNextPage()
                  }
                }
              }

              if isLoadingMore {
                loading
              } else if let message = errorMessage {
                retryRow(message: message)
              }
            }
          }
        }
        .padding()
      }
    }
    .task(id: searchTerm) {
      if searchTerm != nil {
        try? await Task.sleep(for: .milliseconds(300))
      }
      guard !Task.isCancelled else {
        return
      }
      await reloadBranches()
    }
  }

  @ViewBuilder
  private var listHeader: some View {
    HStack {
      Text("BRANCHES")
        .font(.caption)
        .foregroundStyle(.secondary)

      Spacer()

      Button {
        isSearchPresented.toggle()
        if !isSearchPresented {
          searchText = ""
        }
      } label: {
        Image(systemName: isSearchPresented ? "xmark" : "magnifyingglass")
      }
      .accessibilityLabel(isSearchPresented ? "Close branch search" : "Search branches")
    }

    if isSearchPresented {
      HStack(spacing: 8) {
        Image(systemName: "magnifyingglass")
          .foregroundStyle(.secondary)
        TextField("Search branches", text: $searchText)
          .textInputAutocapitalization(.never)
          .autocorrectionDisabled()
        if !searchText.isEmpty {
          Button {
            searchText = ""
          } label: {
            Image(systemName: "xmark.circle.fill")
              .foregroundStyle(.secondary)
          }
          .accessibilityLabel("Clear branch search")
        }
      }
      .padding(10)
      .background(Color.expoSecondarySystemBackground)
      .clipShape(RoundedRectangle(cornerRadius: 10))
    }
  }

  private func reloadBranches() async {
    branches = []
    errorMessage = nil
    isLoadingInitial = false
    isLoadingMore = false
    pagination.reset()
    await loadInitialPage()
  }

  private func loadInitialPage() async {
    guard !isLoadingInitial else {
      return
    }
    let requestedSearchTerm = searchTerm
    isLoadingInitial = true
    errorMessage = nil

    do {
      let page = try await Queries.getBranches(
        appId: viewModel.structuredBuildInfo.appId,
        after: nil,
        first: pagination.pageSize,
        runtimeVersion: viewModel.structuredBuildInfo.runtimeVersion,
        platform: "IOS",
        searchTerm: requestedSearchTerm
      )

      guard !Task.isCancelled, requestedSearchTerm == searchTerm else {
        return
      }
      branches = page.branches
      pagination.didReceivePage(pageInfo: page.pageInfo)
    } catch {
      if !Task.isCancelled, requestedSearchTerm == searchTerm {
        errorMessage = error.localizedDescription
      }
    }

    if !Task.isCancelled, requestedSearchTerm == searchTerm {
      isLoadingInitial = false
    }
  }

  private func loadNextPage() {
    guard !isLoadingInitial, !isLoadingMore, pagination.hasMore else {
      return
    }

    Task {
      await loadNextPage()
    }
  }

  private func loadNextPage() async {
    guard !isLoadingInitial, !isLoadingMore, pagination.hasMore,
          let cursor = pagination.nextCursor else {
      return
    }

    let requestedSearchTerm = searchTerm
    isLoadingMore = true
    errorMessage = nil

    do {
      let page = try await Queries.getBranches(
        appId: viewModel.structuredBuildInfo.appId,
        after: cursor,
        first: pagination.pageSize,
        runtimeVersion: viewModel.structuredBuildInfo.runtimeVersion,
        platform: "IOS",
        searchTerm: requestedSearchTerm
      )

      guard !Task.isCancelled, requestedSearchTerm == searchTerm else {
        return
      }
      branches.append(contentsOf: page.branches)
      pagination.didReceivePage(pageInfo: page.pageInfo)
    } catch {
      if !Task.isCancelled, requestedSearchTerm == searchTerm {
        errorMessage = error.localizedDescription
      }
    }

    if !Task.isCancelled, requestedSearchTerm == searchTerm {
      isLoadingMore = false
    }
  }

  private var loading: some View {
    HStack {
      Spacer()
      ProgressView()
        .scaleEffect(1.2)
      Spacer()
    }
    .padding()
  }

  private func errorView(message: String) -> some View {
    VStack(spacing: 12) {
      Image(systemName: "exclamationmark.triangle")
        .foregroundColor(.red)
        .font(.title2)

      Text("Error loading branches")
        .font(.headline)

      Text(message)
        .font(.caption)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)

      Button("Retry") {
        Task {
          await reloadBranches()
        }
      }
      .buttonStyle(.borderedProminent)
    }
    .padding()
  }

  private var emptyBranches: some View {
    VStack(spacing: 16) {
      Image(systemName: "arrow.triangle.branch")
        .resizable()
        .scaledToFit()
        .frame(width: 44, height: 44)
        .foregroundColor(.gray)

      VStack(spacing: 8) {
        Text(searchTerm == nil ? "No branches available" : "No matching branches")
          .font(.headline)
          .multilineTextAlignment(.center)

        Text(searchTerm == nil
          ? "Publish an update with EAS Update and it will appear here."
          : "Try a different branch name.")
          .font(.system(size: 14))
          .multilineTextAlignment(.center)
          .foregroundStyle(.secondary)

        if searchTerm == nil,
           let destination = URL(string: "https://docs.expo.dev/eas-update/getting-started/") {
          Link("Learn how to publish", destination: destination)
            .font(.system(size: 14))
            .foregroundColor(.blue)
        }
      }
    }
    .padding()
  }

  private func retryRow(message: String) -> some View {
    VStack(spacing: 8) {
      Text(message)
        .font(.caption)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)

      Button("Retry") {
        loadNextPage()
      }
      .buttonStyle(.bordered)
    }
    .frame(maxWidth: .infinity)
    .padding()
  }

  private func branchCard(_ branch: Branch) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        BranchBadge(branchName: branch.name)
        Spacer()
        Image(systemName: "chevron.right")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      if let update = branch.compatibleUpdate {
        HStack(alignment: .top, spacing: 8) {
          Image("update-icon", bundle: getDevLauncherBundle())
            .resizable()
            .frame(width: 16, height: 16)

          VStack(alignment: .leading, spacing: 4) {
            Text("Update \"\(update.message.isEmpty ? update.id : update.message)\"")
              .font(.system(size: 15, weight: .semibold))
              .lineLimit(1)
            Text("Published \(formattedUpdateDate(update.createdAt))")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }
      } else {
        Label("No compatible update found for this branch.", systemImage: "exclamationmark.triangle")
          .font(.subheadline.weight(.medium))
          .foregroundStyle(.orange)
      }
    }
    .padding()
    .background(Color.expoSecondarySystemBackground)
    .clipShape(RoundedRectangle(cornerRadius: 12))
  }
}
