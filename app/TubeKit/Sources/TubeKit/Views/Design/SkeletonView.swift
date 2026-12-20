import SwiftUI

/// 通用 shimmer 占位块。一个浅色填充矩形，上面叠一层 1.4s 循环扫过的高光。
/// 业务层不直接用这个，用 `BangumiCardSkeleton` / `BangumiSkeletonGrid`。
struct ShimmerBlock: View {
    var cornerRadius: CGFloat = 8
    @State private var phase: CGFloat = -1

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        GeometryReader { geo in
            shape
                .fill(Color.secondary.opacity(0.14))
                .overlay(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0), location: 0.0),
                            .init(color: .white.opacity(0.30), location: 0.5),
                            .init(color: .white.opacity(0), location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.5)
                    .offset(x: phase * (geo.size.width + geo.size.width * 0.5))
                )
                .clipShape(shape)
        }
        .onAppear {
            withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                phase = 1
            }
        }
    }
}

/// 一个番剧卡尺寸的骨架占位 —— 3:4 封面 + 两行标题。布局严格对齐 BangumiCard。
public struct BangumiCardSkeleton: View {
    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: BangumiCardLayout.spacing) {
            ShimmerBlock(cornerRadius: BangumiCardLayout.coverCornerRadius)
                .aspectRatio(BangumiCardLayout.coverAspectRatio, contentMode: .fit)
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 6) {
                ShimmerBlock(cornerRadius: 4)
                    .frame(height: 11)
                GeometryReader { geo in
                    ShimmerBlock(cornerRadius: 4)
                        .frame(width: max(0, geo.size.width * 0.62), height: 11)
                }
                .frame(height: 11)
            }
            .frame(height: BangumiCardLayout.titleHeight, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

/// 番剧宫格的骨架版本。和 `BangumiGrid` 共用 `BangumiGridLayout.columns(isCompact:compactColumnCount:)`
/// 与行距，确保窄屏 3 列 / 2 列以及宽屏自适应列数下，骨架屏和正式内容对齐。
public struct BangumiSkeletonGrid: View {
    private let explicitPlaceholderCount: Int?
    private let compactColumnCount: Int
    private let compactRows: Int
    private let regularPlaceholderCount: Int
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

    /// - Parameters:
    ///   - placeholderCount: 显式指定占位卡数量；为 `nil` 时按列数与行数自动补满整行。
    ///   - compactColumnCount: 窄屏宫格列数（为 `nil` 时用默认 3 列，可由密度开关切到 2 列）。
    ///   - compactRows: 窄屏自动计算数量时的行数（为 `nil` 时用首屏默认 4 行）。
    ///   - regularPlaceholderCount: 宽屏自动计算数量时的占位卡数（为 `nil` 时用默认 8 张）。
    public init(
        placeholderCount: Int? = nil,
        compactColumnCount: Int? = nil,
        compactRows: Int? = nil,
        regularPlaceholderCount: Int? = nil
    ) {
        self.explicitPlaceholderCount = placeholderCount
        self.compactColumnCount = compactColumnCount ?? BangumiGridLayout.compactColumnCount
        self.compactRows = compactRows ?? BangumiGridLayout.initialSkeletonRows
        self.regularPlaceholderCount = regularPlaceholderCount ?? BangumiGridLayout.regularInitialSkeletonCount
    }

    /// 分页加载更多时的底部骨架屏：窄屏补齐一整行（3 列 3 张 / 2 列 2 张），宽屏渲染 4 张。
    public static func loadMore(
        compactColumnCount: Int? = nil
    ) -> BangumiSkeletonGrid {
        BangumiSkeletonGrid(
            compactColumnCount: compactColumnCount ?? BangumiGridLayout.compactColumnCount,
            compactRows: BangumiGridLayout.loadMoreSkeletonRows,
            regularPlaceholderCount: BangumiGridLayout.regularLoadMoreSkeletonCount
        )
    }

    private var resolvedPlaceholderCount: Int {
        if let explicitPlaceholderCount {
            return max(1, explicitPlaceholderCount)
        }
        return BangumiGridLayout.skeletonPlaceholderCount(
            isCompact: isCompact,
            compactColumnCount: compactColumnCount,
            compactRows: compactRows,
            regularCount: regularPlaceholderCount
        )
    }

    public var body: some View {
        LazyVGrid(
            columns: BangumiGridLayout.columns(
                isCompact: isCompact,
                compactColumnCount: compactColumnCount
            ),
            alignment: .leading,
            spacing: BangumiGridLayout.verticalSpacing(isCompact: isCompact)
        ) {
            ForEach(0..<resolvedPlaceholderCount, id: \.self) { _ in
                BangumiCardSkeleton()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }
}
