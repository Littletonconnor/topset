// The Friends schemas, spread into NAMED_SCHEMAS in contract.ts: friends,
// sharing, the tab and a friend's page, challenges with their results
// and trophies, and runs together, so Swift gets a named type for each.
import type { z } from "zod";
import * as automaticChallenges from "./automaticChallenges.ts";
import * as challengeParts from "./challengeParts.ts";
import * as challengeGames from "./challengeGames.ts";
import * as challengeResults from "./challengeResults.ts";
import * as challenges from "./challenges.ts";
import * as findPeople from "./findPeople.ts";
import * as friendLeaderboard from "./friendLeaderboard.ts";
import * as friendLifts from "./friendLifts.ts";
import * as friendPage from "./friendPage.ts";
import * as friendProgram from "./friendProgram.ts";
import * as friends from "./friends.ts";
import * as friendMonth from "./friendMonth.ts";
import * as friendPhotos from "./friendPhotos.ts";
import * as friendsTab from "./friendsTab.ts";
import * as ranWith from "./ranWith.ts";
import * as sharedLinks from "./sharedLinks.ts";
import { WorkoutSender } from "./workoutSender.ts";

export const FRIEND_SCHEMAS = {
  FriendCode: friends.FriendCode,
  FriendLink: friends.FriendLink,
  FriendInvite: friends.FriendInvite,
  FriendSharing: friends.FriendSharing,
  LiftLevelName: friends.LiftLevelName,
  FriendWeek: friends.FriendWeek,
  FriendTopSet: friends.FriendTopSet,
  FriendLift: friends.FriendLift,
  Cheerer: friends.Cheerer,
  FriendWorkout: friends.FriendWorkout,
  Friend: friends.Friend,
  FriendOfFriend: findPeople.FriendOfFriend,
  WorkoutSender,
  FriendAsk: findPeople.FriendAsk,
  ListedLifter: findPeople.ListedLifter,
  FindPeople: findPeople.FindPeople,
  BlockedLifter: friends.BlockedLifter,
  StrengthRow: friends.StrengthRow,
  StrengthBoard: friends.StrengthBoard,
  WeekPlate: friends.WeekPlate,
  WeekDistance: friends.WeekDistance,
  WeekTogether: friends.WeekTogether,
  PartnerWorkout: friendProgram.PartnerWorkout,
  ProgramPartner: friendProgram.ProgramPartner,
  ProgramTogether: friendProgram.ProgramTogether,
  SharedProgram: friendProgram.SharedProgram,
  ProgramJoin: friendProgram.ProgramJoin,
  FriendsTab: friendsTab.FriendsTab,
  SharedLift: friendPage.SharedLift,
  LiftWeight: friendPage.LiftWeight,
  TrainedLift: friendPage.TrainedLift,
  FriendPage: friendPage.FriendPage,
  FriendLiftDay: friendLifts.FriendLiftDay,
  FriendLiftHistory: friendLifts.FriendLiftHistory,
  FriendLifts: friendLifts.FriendLifts,
  FriendReportSpec: friends.FriendReportSpec,
  PhotoVersion: friendPhotos.PhotoVersion,
  PhotoSpec: friendPhotos.PhotoSpec,
  FriendPhoto: friendPhotos.FriendPhoto,
  FriendPhotoVersion: friendPhotos.FriendPhotoVersion,
  FriendPhotos: friendPhotos.FriendPhotos,
  MonthAwardKind: friendMonth.MonthAwardKind,
  MonthPerson: friendMonth.MonthPerson,
  MonthAward: friendMonth.MonthAward,
  FriendsMonth: friendMonth.FriendsMonth,
  Leader: friendLeaderboard.Leader,
  LeaderRecordKind: friendLeaderboard.LeaderRecordKind,
  RecordEntry: friendLeaderboard.RecordEntry,
  LeaderRecord: friendLeaderboard.LeaderRecord,
  LeaderBest: friendLeaderboard.LeaderBest,
  FriendLeaderboard: friendLeaderboard.FriendLeaderboard,
  BallNow: challengeGames.BallNow,
  BingoSquare: challengeGames.BingoSquare,
  SunNow: challengeGames.SunNow,
  MatchMove: challengeGames.MatchMove,
  MatchNow: challengeGames.MatchNow,
  BallThrow: challengeGames.BallThrow,
  MatchCall: challengeGames.MatchCall,
  MatchDone: challengeGames.MatchDone,
  LetterTaken: challengeGames.LetterTaken,
  FirstThere: challengeGames.FirstThere,
  PlayingCard: challengeGames.PlayingCard,
  PushUpsDone: challengeGames.PushUpsDone,
  HangDone: challengeGames.HangDone,
  DeckDone: challengeGames.DeckDone,
  TakeBack: challengeGames.TakeBack,
  ChallengePlay: challengeGames.ChallengePlay,
  ChallengeKind: challenges.ChallengeKind,
  ChallengeSpec: challenges.ChallengeSpec,
  ChallengeMember: challenges.ChallengeMember,
  Challenge: challenges.Challenge,
  ChallengeOutcome: challengeParts.Outcome,
  TrophyKind: challengeParts.TrophyKind,
  TrophyCount: challengeParts.TrophyCount,
  HeadToHead: challengeParts.HeadToHead,
  ResultMember: challengeResults.ResultMember,
  ChallengeResult: challengeResults.ChallengeResult,
  Challenges: challenges.Challenges,
  AutomaticKind: automaticChallenges.AutomaticKind,
  AutomaticStanding: automaticChallenges.AutomaticStanding,
  AutomaticPeriod: automaticChallenges.AutomaticPeriod,
  AutomaticChallenge: automaticChallenges.AutomaticChallenge,
  AutomaticWin: automaticChallenges.AutomaticWin,
  AutomaticChallenges: automaticChallenges.AutomaticChallenges,
  AutomaticSwitch: automaticChallenges.AutomaticSwitch,
  RanWithSpec: ranWith.RanWithSpec,
  RanWithAnswer: ranWith.RanWithAnswer,
  RanWithAsk: ranWith.RanWithAsk,
  RanWithLink: ranWith.RanWithLink,
  RetiredClubs: friendsTab.RetiredClubs,
  RunsTogether: ranWith.RunsTogether,
  RunNearby: ranWith.RunNearby,
  WorkoutLinkLine: sharedLinks.WorkoutLinkLine,
  WorkoutLinkSpec: sharedLinks.WorkoutLinkSpec,
} satisfies Record<string, z.ZodType>;
