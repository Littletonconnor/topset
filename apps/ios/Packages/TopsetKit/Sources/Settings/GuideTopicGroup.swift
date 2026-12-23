/// Topics about one part of the app, under one label in You › Guide.
struct GuideTopicGroup: Identifiable {
    let title: GuideTopic.Words
    let topics: [GuideTopic]
    var id: String { topics.first?.id ?? "" }
}
