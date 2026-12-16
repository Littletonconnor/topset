// Who calibration reads: the lifter's experience, sex, bodyweight, practice
// near failure and learned rating offset. Ported from
// packages/training/src/calibration/types.ts.

/// The lifter as calibration reads them.
public struct CalibrationLifter: Codable, Hashable, Sendable {
    public var experience: Experience
    public var sex: String?
    public var bodyweightLb: Double?
    /// Sessions, on any lift, with a set at RPE 9 or 10: practice at rating effort.
    public var nearFailureSessions: Int
    /// The lifter's learned rating offset, when it has evidence; it replaces the lean by experience.
    public var ratingOffset: RatingOffset?

    public init(
        experience: Experience, sex: String?, bodyweightLb: Double?, nearFailureSessions: Int,
        ratingOffset: RatingOffset? = nil
    ) {
        self.experience = experience
        self.sex = sex
        self.bodyweightLb = bodyweightLb
        self.nearFailureSessions = nearFailureSessions
        self.ratingOffset = ratingOffset
    }
}
