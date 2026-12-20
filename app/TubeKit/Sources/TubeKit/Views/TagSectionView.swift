import SwiftUI

/// 单个分区的全量列表页（「查看全部」入口）。
public struct TagSectionView: View {
    @State private var model: TagBrowseViewModel
    var onTapItem: (BangumiItem) -> Void
    /// 窄屏宫格密度（3 列 / 2 列），与追番页共用同一份持久化设置。
    @AppStorage(FollowGridSettings.densityKey) private var gridDensityRaw: String =
        FollowGridSettings.densityDefault.rawValue
    #if os(iOS)
        @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    private var isCompact: Bool {
        #if os(iOS)
            return sizeClass == .compact
        #else
            return false
        #endif
    }

    private var gridDensity: FollowGridDensity {
        FollowGridSettings.density(rawValue: gridDensityRaw)
    }

    private var showsDensityToggle: Bool {
        isCompact && (!model.items.isEmpty || model.isLoading)
    }

    public init(
        api: BangumiAPIClientProtocol,
        tag: String,
        onTapItem: @escaping (BangumiItem) -> Void
    ) {
        _model = State(initialValue: TagBrowseViewModel(api: api, tag: tag))
        self.onTapItem = onTapItem
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScrollToTopAnchor()
                LazyVStack(alignment: .leading, spacing: 16) {
                    if model.isLoading && model.items.isEmpty {
                        BangumiSkeletonGrid(compactColumnCount: gridDensity.columnCount)
                    } else if model.loadFailed {
                        EmptyStateView(
                            systemImage: "wifi.exclamationmark",
                            title: "加载失败",
                            message: model.lastError?.userMessage ?? "请检查网络后重试。",
                            tone: .warning,
                            actionTitle: "重试",
                            action: { Task { await model.reload() } }
                        )
                        .padding(.top, 20)
                    } else if model.items.isEmpty {
                        EmptyStateView(
                            systemImage: "sparkles",
                            title: "暂无番剧",
                            message: "这个分区暂时没有内容。"
                        )
                        .padding(.top, 20)
                    } else {
                        BangumiGrid(
                            items: model.items,
                            onTapItem: onTapItem,
                            onLoadMore: { item in
                                await model.loadMoreIfNeeded(currentItem: item)
                            },
                            compactColumnCount: gridDensity.columnCount
                        ) {
                            if model.isLoadingMore {
                                BangumiSkeletonGrid.loadMore(
                                    compactColumnCount: gridDensity.columnCount
                                )
                                .padding(.top, 4)
                            }
                        }
                    }
                }
                .padding(TubePageLayout.horizontalPadding)
            }
        }
        .scrollToTop()
        .task { await model.loadInitialIfNeeded() }
        .refreshable { await model.reload() }
        .tubePageStyle()
        .navigationTitle(model.title)
        .toolbar {
            if showsDensityToggle {
                ToolbarItem(placement: .primaryAction) {
                    BangumiGridDensityButton(densityRaw: $gridDensityRaw)
                }
            }
        }
    }
}
