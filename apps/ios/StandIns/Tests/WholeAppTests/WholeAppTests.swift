import Testing

/// Tests that run the app as a lifter does. One at a time and in a process of their own (linux.sh), because
/// the lifter's unit, effort scale and rest setting belong to the whole app.
@Suite("Whole app", .serialized)
struct WholeAppTests {}
