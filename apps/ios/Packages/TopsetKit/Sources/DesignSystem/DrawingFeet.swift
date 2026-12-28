import CoreGraphics

/// How far down its square each drawing goes. The drawings leave different
/// room under the lifter, and a lifter must stand on the ground. Measured
/// ahead of time into `DrawingFeet.json`, because finding it means drawing the
/// lifter once more, which held up the first look at every new lift.
/// `LiftSceneTests` measures every drawing again and prints the table a new
/// or changed drawing needs.
enum DrawingFeet {
    /// The rows of the small copy each drawing was measured on.
    nonisolated static let rows = 48
    /// The lowest row each drawing reaches, counting from 1 at the top.
    nonisolated static let lowest: [String: Int] = ExerciseIconMap.read("DrawingFeet")

    /// From 0 at the top to 1 at the bottom.
    static func height(of drawing: String) -> CGFloat {
        lowest[drawing].map { CGFloat($0) / CGFloat(rows) } ?? 1
    }
}
