import CoreGraphics

/// Spacing on a 4 pt base. The screen side margin is `s4`.
public enum Space {
    public static let s1: CGFloat = 4
    public static let s2: CGFloat = 8
    public static let s3: CGFloat = 12
    public static let s4: CGFloat = 16
    public static let s5: CGFloat = 20
    public static let s6: CGFloat = 24
    public static let s8: CGFloat = 32
}

/// Corner radii grow with the size of the thing they round, so nested shapes
/// stay concentric with the phone's corner.
public enum Radius {
    /// Icon tiles, small chips, week-strip days.
    public static let sm: CGFloat = 12
    /// RPE pills, stat tiles.
    public static let md: CGFloat = 16
    /// Cards, list groups, set rows.
    public static let lg: CGFloat = 20
    /// Primary buttons, hero cards.
    public static let xl: CGFloat = 24
    /// The action dock and sheets.
    public static let dock: CGFloat = 38
}

/// Tap target sizes in points.
public enum HitTarget {
    /// Apple's minimum. Navigation and secondary screens only.
    public static let min: CGFloat = 44
    /// Every control on the logging screen, the dock and the Live Activity.
    public static let gym: CGFloat = 56
    /// The one primary action per screen: Log set, Start, Finish.
    public static let primary: CGFloat = 64
}
