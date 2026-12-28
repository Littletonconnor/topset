// Which contract entities the phone stores as SwiftData models, and how. The
// generator in swiftModels.ts walks each schema's fields; what is here is only
// what a rule can't decide: a Swift name that differs from the field's, a
// default other than the type's empty value, and the phone-only properties
// (relationships, sign-in, what the phone has asked) that the server never sees.

/** One field stored differently from the rule: by path, such as "dumbbells.min_lb". */
export interface FieldOverride {
  /** The Swift property name, when the camel-cased path is not it. */
  readonly name?: string;
  /** A Swift type, when the phone keeps less than the contract, such as a rule's kind only. */
  readonly type?: string;
  /** The Swift default expression. */
  readonly default?: string;
}

export interface SwiftModelSpec {
  /** A key of NAMED_SCHEMAS. */
  readonly schema: string;
  /** The @Model class. */
  readonly className: string;
  /** What the class is, for its doc comment. */
  readonly doc: string;
  /** Contract fields the phone does not store. Row meta is never stored. */
  readonly skip?: readonly string[];
  readonly fields?: Readonly<Record<string, FieldOverride>>;
  /** Phone-only stored properties, as Swift declarations. */
  readonly local?: readonly string[];
}

export const SWIFT_MODELS: readonly SwiftModelSpec[] = [
  {
    schema: "AthleteProfile",
    className: "Athlete",
    doc: "The lifter: who they are, their week and their limits. One per account.",
    fields: {
      tz: { default: "TimeZone.current.identifier" },
      experience: { default: '"intermediate"' },
      goal: { default: '"general"' },
      // Lifters from before signing up stopped asking had to answer.
      basics_answered: { default: "true" },
      "schedule.days": { name: "trainingDaysRaw" },
      // Optional on the phone: setup lets the lifter skip it.
      "schedule.session_minutes": { name: "sessionMinutes", type: "Int?", default: "nil" },
      constraints: { name: "limitsData" },
      exercise_notes: { name: "exerciseNotesData" },
    },
    local: [
      "public var email: String? = nil",
      "public var appleUserID: String? = nil",
      'var signInRaw: String = "email"',
      "public var createdAt: Date = Date.now",
      String.raw`@Relationship(deleteRule: .cascade, inverse: \Preferences.athlete)`,
      "public var preferences: Preferences? = nil",
      String.raw`@Relationship(deleteRule: .cascade, inverse: \Gym.athlete)`,
      "public var gyms: [Gym] = []",
    ],
  },
  {
    schema: "SettingsSpec",
    className: "Preferences",
    doc: "How the app behaves: rest, RPE, progression, appearance and notifications. One per athlete.",
    // Does nothing; the server keeps it only for app builds from before 16 Dec.
    skip: ["show_last_time"],
    fields: {
      rest_compound_s: { name: "restCompoundSeconds", default: "150" },
      rest_accessory_s: { name: "restAccessorySeconds", default: "90" },
      rest_autostart: { default: "true" },
      rpe_prompt: { default: '"working"' },
      // The phone sets the rule's kind; its other fields take the contract's defaults when sent.
      default_progression: { name: "progressionRaw", type: "String", default: '"double"' },
      "steps_lb.barbell": { name: "stepBarbellLb", default: "5" },
      "steps_lb.dumbbell": { name: "stepDumbbellLb", default: "5" },
      "steps_lb.machine": { name: "stepMachineLb", default: "5" },
      "steps_lb.cable": { name: "stepCableLb", default: "5" },
      suggest_warmups: { default: "true" },
      keep_awake: { default: "true" },
      appearance: { default: '"system"' },
      haptics: { default: '"full"' },
      sounds: { default: "true" },
      "notify.rest_done": { default: "true" },
      "notify.ai_drafts": { name: "notifyAIDrafts", default: "true" },
      // Minutes after midnight; sent as "07:30".
      "notify.reminder_time": { name: "reminderMinutes", type: "Int?", default: "nil" },
      "notify.still_running": { default: "true" },
      "notify.new_bests": { default: "true" },
      "notify.challenge_results": { default: "true" },
      live_activity: { default: "true" },
      // A new lifter gets their region's unit at setup; phones from before units read pounds.
      units: { name: "unitsRaw", default: '"lb"' },
    },
    local: [
      "public var athlete: Athlete? = nil",
      "public var askedForHealth = false",
      "public var askedForNotifications = false",
    ],
  },
  {
    schema: "GymSpec",
    className: "Gym",
    doc: "A gym the lifter trains in. The default one decides plate math and suggested loads.",
    fields: {
      bar_lb: { default: "45" },
      "dumbbells.min_lb": { name: "dumbbellMinLb", default: "5" },
      "dumbbells.max_lb": { name: "dumbbellMaxLb", default: "100" },
      "dumbbells.step_lb": { name: "dumbbellStepLb", default: "5" },
      machine_step_lb: { default: "5" },
      removed_exercises: { name: "removedExercises", type: "[String]", default: "[]" },
    },
    local: ["public var athlete: Athlete? = nil", "public var createdAt: Date = Date.now"],
  },
  {
    schema: "AiConnection",
    className: "AIConnection",
    doc: "An AI the lifter connected, as the server last sent it, with the switches set in the app.",
    fields: {
      client: { default: '"other"' },
      auto_accept: { default: '"off"' },
      save_reports: { default: "true" },
      shares_health: { default: "true" },
      posts_to_home: { default: "true" },
    },
    local: [
      "/// Whether the one-time auto-accept offer was shown after connecting.",
      "public var offeredAutoAccept = false",
      "public var connectedAt: Date = Date.now",
    ],
  },
  {
    schema: "SavedReport",
    className: "SavedReport",
    doc: "An AI's weekly check-in or block review, as it was saved. Home shows the newest; Program › Reports keeps all.",
    fields: {
      "sections.headline": { name: "headline" },
      "sections.lifts": { name: "liftsData" },
      "sections.volume": { name: "volume" },
      "sections.recovery": { name: "recovery" },
      "sections.carry_forward": { name: "carryForward" },
      "sections.next": { name: "next" },
    },
    local: ["/// When the lifter opened it; nil keeps its card on Home.", "public var seenAt: Date? = nil"],
  },
];
