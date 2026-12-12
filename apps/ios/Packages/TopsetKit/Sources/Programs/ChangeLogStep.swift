/// Where the change log goes next.
enum ChangeLogStep: Hashable {
    case version(programID: String, number: Int)
    case program(String)
}
