import XCTest
@testable import RelevaSDK

/// Where the close control sits. No display type reserves space for it — it is drawn over the
/// content — so the only geometry left here is the control's own: it is placed by its visible
/// button and its tap target grows outward around it, as in sdk-react-native. That the content
/// runs under it is observed in `BannerQAFixtureTests` and `BannerOverlaySnapshotTests`.
final class BannerChromeCloseControlTests: XCTestCase {
    private func style(fontSize: String? = nil) -> BannerCloseButtonStyle {
        BannerCloseButtonStyle(cssStyles: fontSize.map { ["closeFontSize": .string($0)] } ?? [:])
    }

    /// The tap target is centred on the visible button, so it reaches past it by half the
    /// difference: 6 pt at the default, nothing once the button is 44 pt.
    func testTheTapTargetGrowsOutwardAroundTheVisibleButton() {
        XCTAssertEqual(BannerChrome.closeRing(style()), 6)
        XCTAssertEqual(BannerChrome.closeRing(style(fontSize: "24")), 1)
        XCTAssertEqual(BannerChrome.closeRing(style(fontSize: "26")), 0)
    }

    /// The hit box is Apple's 44 pt minimum touch target.
    func testTheHitBoxIsApplesMinimumTouchTarget() {
        XCTAssertGreaterThanOrEqual(BannerChrome.closeControlHitBox, 44)
    }

    /// What the card's minimum height rests on: the tap target is 44 pt at every size the
    /// clamped range yields, so the largest one plus the control's inset is a constant and a
    /// card floored by it cannot move with the control's styling.
    func testTheTapTargetIsTheSameSizeAtEveryClampedFontSize() {
        for fontSize in ["0", "8", "14", "24", "26", "99"] {
            XCTAssertEqual(style(fontSize: fontSize).hitSide, BannerChrome.closeControlHitBox, "closeFontSize \(fontSize)")
        }
        var deepest: CGFloat = 0
        for fontSize in ["0", "8", "14", "24", "26", "99"] {
            let size = style(fontSize: fontSize)
            let reach = BannerChrome.closeControlInset - BannerChrome.closeRing(size) + size.hitSide
            XCTAssertLessThanOrEqual(reach, BannerChrome.closeMinimumCardHeight, "closeFontSize \(fontSize)")
            deepest = max(deepest, reach)
        }
        XCTAssertEqual(deepest, BannerChrome.closeMinimumCardHeight)
    }
}
