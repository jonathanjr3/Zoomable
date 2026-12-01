import SwiftUI
import Testing
import UIKit

@testable import Zoomable

@MainActor
struct ZoomableTests {
    struct Box: View {
        var width: CGFloat
        var height: CGFloat
        var body: some View { Color.red.frame(width: width, height: height) }
    }

    /// A controller laid out in a window of 400 x 400 points.
    private func makeController(
        _ content: Box,
        initial: ZoomLevel = .fit
    ) -> (ZoomableViewController<Box>, UIWindow) {
        let controller = ZoomableViewController(
            rootView: content,
            initialZoomLevel: initial,
            primaryZoomLevel: .fit,
            secondaryZoomLevel: .fill
        )
        controller.scrollView.maximumZoomScale = 10
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 400))
        window.rootViewController = controller
        window.isHidden = false
        controller.view.layoutIfNeeded()
        return (controller, window)
    }

    @Test(arguments: [
        (ZoomLevel.fit, CGFloat(2)), (.fill, 4), (.scaledFit(scale: 1.5), 3), (.boundedFill(maxScaledFit: 1.25), 2.5),
    ])
    func initialZoomLevel(level: ZoomLevel, scale: CGFloat) {
        let (controller, window) = makeController(Box(width: 200, height: 100), initial: level)
        withExtendedLifetime(window) {
            #expect(abs(controller.scrollView.zoomScale - scale) < 0.001)
        }
    }

    @Test func smallContentIsCentered() {
        let (controller, window) = makeController(Box(width: 200, height: 100))
        withExtendedLifetime(window) {
            #expect(controller.scrollView.contentInset == UIEdgeInsets(top: 100, left: 0, bottom: 100, right: 0))
        }
    }

    @Test func contentThatChangesSizeIsFittedAgain() {
        let (controller, window) = makeController(Box(width: 200, height: 100))
        withExtendedLifetime(window) {
            controller.updateContent(Box(width: 50, height: 100))
            #expect(controller.originalContentSize == CGSize(width: 50, height: 100))
            #expect(abs(controller.scrollView.zoomScale - 4) < 0.001)
            #expect(controller.scrollView.contentInset == UIEdgeInsets(top: 0, left: 100, bottom: 0, right: 100))
        }
    }

    @Test func flexibleContentKeepsItsIdealSize() {
        struct Flexible: View {
            var body: some View { Color.red.frame(idealWidth: 100, maxWidth: 400, idealHeight: 50, maxHeight: 400) }
        }
        let controller = ZoomableViewController(
            rootView: Flexible(), initialZoomLevel: .fit, primaryZoomLevel: .fit, secondaryZoomLevel: .fill
        )
        let size = controller.originalContentSize
        controller.updateContent(Flexible())
        #expect(controller.originalContentSize == size)
    }

    @Test func contentOfTheSameSizeKeepsTheZoom() {
        let (controller, window) = makeController(Box(width: 200, height: 100))
        withExtendedLifetime(window) {
            controller.scrollView.zoomScale = 5
            controller.updateContent(Box(width: 200, height: 100))
            #expect(controller.scrollView.zoomScale == 5)
        }
    }
}
