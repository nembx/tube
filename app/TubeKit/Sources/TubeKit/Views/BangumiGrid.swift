import SwiftUI

/// 番剧宫格布局参数。按「固定 item 首选宽度」让 `LazyVGrid` 自适应列数。
enum BangumiGridLayout {
    static let horizontalSpacing: CGFloat = 14
    static let verticalSpacing: CGFloat = 18
    /// 单卡最小宽度。列数 = 容器能放下多少个 ≥ 此宽度的 cell。
    static let preferredItemWidth: CGFloat = 150
    /// 单卡最大宽度。剩余空间不够再塞一列时，cell 最多涨到这里，避免被拉成海报墙。
    static let maximumItemWidth: CGFloat = 200

    static var columns: [GridItem] {
        [
            GridItem(
                .adaptive(minimum: preferredItemWidth, maximum: maximumItemWidth),
                spacing: horizontalSpacing,
                alignment: .top
            )
        ]
    }

    /// 窄屏（iPhone）默认 3 列。自适应那套在手机上只排得下 2 列，单卡被撑到 170–190pt，
    /// 比首页横向行的 130pt 卡大一圈；3 列约 108–121pt，和首页一个量级。
    /// 列间距沿用首页横向行的卡距，让两处节奏一致。
    /// 追番、分区、搜索等窄屏宫格页可通过密度开关在 3 列 / 2 列之间统一切换（`FollowGridDensity`）。
    static let compactColumnCount: Int = 3
    static let compactHorizontalSpacing: CGFloat = BangumiSectionLayout.cardSpacing
    static let compactVerticalSpacing: CGFloat = 16

    /// 骨架屏首屏默认行数（窄屏按列数铺满整行：3 列 12 张 / 2 列 8 张）。
    static let initialSkeletonRows: Int = 4
    /// 骨架屏分页加载默认行数（窄屏补齐一整行：3 列 3 张 / 2 列 2 张）。
    static let loadMoreSkeletonRows: Int = 1
    /// 宽屏自适应宫格的默认占位卡数。
    static let regularInitialSkeletonCount: Int = 8
    static let regularLoadMoreSkeletonCount: Int = 4

    static var compactColumns: [GridItem] {
        compactColumns(count: compactColumnCount)
    }

    /// 按指定列数给窄屏排宫格。密度开关传 2 或 3。
    static func compactColumns(count: Int) -> [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: compactHorizontalSpacing, alignment: .top),
            count: max(1, count)
        )
    }

    /// 按当前 size class 与窄屏列数返回列定义，`BangumiGrid` 与 `BangumiSkeletonGrid` 共用，
    /// 保证加载中骨架屏与加载完成后的内容列数严格一致。
    static func columns(
        isCompact: Bool,
        compactColumnCount: Int = compactColumnCount
    ) -> [GridItem] {
        isCompact ? compactColumns(count: compactColumnCount) : columns
    }

    /// 按当前 size class 返回行间距，`BangumiGrid` 与 `BangumiSkeletonGrid` 共用。
    static func verticalSpacing(isCompact: Bool) -> CGFloat {
        isCompact ? compactVerticalSpacing : verticalSpacing
    }

    /// 骨架屏占位卡数量：窄屏按「行数 × 列数」保证每行铺满，宽屏走自适应默认数量。
    static func skeletonPlaceholderCount(
        isCompact: Bool,
        compactColumnCount: Int = compactColumnCount,
        compactRows: Int = initialSkeletonRows,
        regularCount: Int = regularInitialSkeletonCount
    ) -> Int {
        if isCompact {
            return max(1, compactColumnCount) * max(1, compactRows)
        }
        return max(1, regularCount)
    }

    /// 窄屏单卡的宽度，给测试和预览估算用。
    static func compactItemWidth(forWidth width: CGFloat, count: Int = compactColumnCount) -> CGFloat {
        let columns = max(1, count)
        let gaps = CGFloat(columns - 1) * compactHorizontalSpacing
        return max(0, (width - gaps) / CGFloat(columns))
    }

    /// 根据容器可用宽度估算列数（测试 / 调试用；真实布局交给 `GridItem.adaptive`）。
    ///
    /// 公式：`n * preferred + (n - 1) * spacing ≤ width`
    /// → `n ≤ (width + spacing) / (preferred + spacing)`
    static func columnCount(forWidth width: CGFloat) -> Int {
        let minimumColumnCount = 1
        guard width.isFinite, width > 0 else { return minimumColumnCount }
        let unit = preferredItemWidth + horizontalSpacing
        let raw = Int(floor((width + horizontalSpacing) / unit))
        return max(minimumColumnCount, raw)
    }
}

/// 响应式番剧宫格。窄屏按固定列数（默认 3，追番页可切 2）；宽屏用 `GridItem.adaptive` 按首选宽度自动算列数；
/// footer 放在 grid 下方，避免再依赖 GeometryReader 量宽（ScrollView 里容易量错、锁死 2 列）。
public struct BangumiGrid<Footer: View>: View {
    private let items: [BangumiItem]
    private let onTapItem: (BangumiItem) -> Void
    private let onLoadMore: (BangumiItem) async -> Void
    /// 窄屏宫格列数。默认 3 列，追番 / 分区 / 搜索页可通过密度开关切 2 列。
    private let compactColumnCount: Int
    private let footer: Footer
    #if os(iOS)
        @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    /// iPhone 走固定列数，iPad / Mac 仍按宽度自适应。
    private var isCompact: Bool {
        #if os(iOS)
            return sizeClass == .compact
        #else
            return false
        #endif
    }

    /// 窄屏按 `BangumiGridLayout` 的默认列数（3）排。
    public init(
        items: [BangumiItem],
        onTapItem: @escaping (BangumiItem) -> Void,
        onLoadMore: @escaping (BangumiItem) async -> Void,
        @ViewBuilder footer: () -> Footer
    ) {
        self.init(
            items: items,
            onTapItem: onTapItem,
            onLoadMore: onLoadMore,
            compactColumnCount: BangumiGridLayout.compactColumnCount,
            footer: footer
        )
    }

    /// - Parameter compactColumnCount: 窄屏宫格列数（3 或 2）。
    public init(
        items: [BangumiItem],
        onTapItem: @escaping (BangumiItem) -> Void,
        onLoadMore: @escaping (BangumiItem) async -> Void,
        compactColumnCount: Int,
        @ViewBuilder footer: () -> Footer
    ) {
        self.items = items
        self.onTapItem = onTapItem
        self.onLoadMore = onLoadMore
        self.compactColumnCount = compactColumnCount
        self.footer = footer()
    }

    public var body: some View {
        let verticalSpacing = BangumiGridLayout.verticalSpacing(isCompact: isCompact)
        VStack(alignment: .leading, spacing: verticalSpacing) {
            LazyVGrid(
                columns: BangumiGridLayout.columns(
                    isCompact: isCompact,
                    compactColumnCount: compactColumnCount
                ),
                alignment: .leading,
                spacing: verticalSpacing
            ) {
                ForEach(items) { item in
                    Button {
                        onTapItem(item)
                    } label: {
                        BangumiCard(item: item)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .contentShape(Rectangle())
                    .bangumiPeek(item: item) { onTapItem(item) }
                    .task {
                        await onLoadMore(item)
                    }
                }
            }
            footer
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 窄屏宫格密度切换按钮（三列 ↔ 两列），供追番、分区、搜索页统一使用。
struct BangumiGridDensityButton: View {
    @Binding var densityRaw: String

    private var density: FollowGridDensity {
        FollowGridSettings.density(rawValue: densityRaw)
    }

    var body: some View {
        Button(action: toggle) {
            Image(systemName: density.systemImage)
                .contentTransition(.symbolEffect(.replace))
        }
        .accessibilityLabel("切换为\(density.toggled.label)宫格")
    }

    private func toggle() {
        withAnimation(.easeInOut(duration: 0.18)) {
            densityRaw = density.toggled.rawValue
        }
    }
}
