import SwiftUI

extension ComponentGallery {
    /// Bars on the ground at each hour, one of them empty and one marked.
    @MainActor static var skyBars: some View {
        VStack(spacing: Space.s3) {
            ForEach(TrailLight.allCases, id: \.self) { light in
                LiftSky(
                    "outdoor-run", light: light, floor: 170, plate: CGPoint(x: 240, y: 60), lifter: 300, figure: 104
                )
                .overlay(alignment: .topLeading) {
                    HStack(spacing: Space.s2) {
                        SkyBar(height: 90, isMarked: false, light: light)
                        SkyBar(height: 0, isMarked: false, light: light)
                        SkyBar(height: 130, isMarked: false, light: light)
                        SkyBar(height: 60, isMarked: true, light: light)
                    }
                    .frame(width: 130, height: 170)
                    .padding(.leading, Space.s5)
                }
                .frame(height: 200)
                .clipped()
            }
        }
    }
}
