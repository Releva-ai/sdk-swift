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
}
