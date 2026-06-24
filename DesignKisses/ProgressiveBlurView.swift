//
//  ProgressiveBlurView.swift
//  DesignKisses
//

import SwiftUI
import UIKit

struct ProgressiveBlur: UIViewRepresentable {
    var maxRadius: CGFloat = 28

    func makeUIView(context: Context) -> VariableBlurUIView {
        VariableBlurUIView(maxRadius: maxRadius)
    }

    func updateUIView(_ uiView: VariableBlurUIView, context: Context) {
        uiView.maxRadius = maxRadius
    }
}

final class VariableBlurUIView: UIVisualEffectView {
    var maxRadius: CGFloat {
        didSet { setNeedsLayout() }
    }

    private let featherMask = CAGradientLayer()

    init(maxRadius: CGFloat) {
        self.maxRadius = maxRadius
        super.init(effect: UIBlurEffect(style: .light))
        isUserInteractionEnabled = false
        layer.mask = featherMask
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()

        guard bounds.width > 0, bounds.height > 0 else { return }

        let filter = (NSClassFromString("CAFilter") as! NSObject.Type)
            .perform(NSSelectorFromString("filterWithType:"), with: "variableBlur")!
            .takeUnretainedValue() as! NSObject

        filter.setValue(maxRadius, forKey: "inputRadius")
        filter.setValue(Self.makeMaskImage(size: bounds.size), forKey: "inputMaskImage")
        filter.setValue(true, forKey: "inputNormalizeEdges")

        subviews.first?.layer.filters = [filter]

        featherMask.frame = bounds
        featherMask.colors = [
            UIColor.black.cgColor,
            UIColor.black.cgColor,
            UIColor.clear.cgColor,
        ]
        featherMask.locations = [0, 0.55, 1]
    }

    private static func makeMaskImage(size: CGSize) -> CGImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let colors = [
                UIColor.black.withAlphaComponent(1.0).cgColor,
                UIColor.black.withAlphaComponent(0.2).cgColor,
                UIColor.black.withAlphaComponent(0.0).cgColor,
            ]
            let locations: [CGFloat] = [0, 0.55, 1]
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors as CFArray,
                locations: locations
            )!

            context.cgContext.drawLinearGradient(
                gradient,
                start: .zero,
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }.cgImage!
    }
}
