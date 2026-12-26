/// Original narrative for the offline Memory Maze campaign. Each recovered
/// object is earned at an existing finish gate, never before a first victory.
library;

const campaignPremise =
    'Floodwater has reached the lower ward. Guide Ori through the keeper’s '
    'last twelve crossings and give the city its warning bell back.';

const campaignPrologue = [
  'The water is on the third stair.',
  'On the hill, the warning bell swings without a sound.',
  'Ori takes the keeper’s lamp. One road still remembers.',
];

const campaignEpilogue =
    'On the upper landing, a child counts the boats. All seven. Ori leans '
    'on the rope. This time the bell calls no one away. It calls them home.';

const _actTitles = ['The Hollow Bell', 'A Hand on the Rope', 'The Last Ferry'];
const _actLabels = ['ACT I', 'ACT II', 'ACT III'];
const _failures = [
  'Ori cups the flame. The chalk line is still there. Study the turns again.',
  'The echo fades, but the keeper’s marks remain. Retrace them from the map.',
  'The last ferry is still waiting. Take a breath and find the way back.',
];

class ChapterRecord {
  const ChapterRecord(this.index, this.place, this.objective, this.brief,
      this.artifact, this.recoveredLine, this.tutorial);
  final int index;
  final String place, objective, brief, artifact, recoveredLine, tutorial;
  int get act => index ~/ 4;
  String get chapterLabel => _actLabels[act];
  String get chapterTitle => _actTitles[act];
  String get failureLine => _failures[act];
}

const campaignStory = <ChapterRecord>[
  ChapterRecord(0, 'Mossgate', 'Find the keeper’s chalk.',
      'A white mark cuts across the landing below the flood line. Ori’s '
      'teacher made that stroke every morning, just before the bell.',
      'Chalk nub', 'The last stroke points uphill. The keeper left on foot.',
      'Trace the map from start to exit. Tap a compass sign below the map to knot a turn for later.'),
  ChapterRecord(1, 'Rune Bridge', 'Recover the ferryman’s token.',
      'At the bridge rail, someone has torn seven brass tokens from a loop. '
      'One lies wedged between the boards.',
      'Ferry token', 'Seven notches. Seven boats. The crossing was not empty.',
      'A gate button walks Ori through its arch. The thumbstick reaches the same door.'),
  ChapterRecord(2, 'Dewfall', 'Follow the lamp wick.',
      'In a city full of wet lanterns, one wick still smells of cedar. '
      'Ori knows who trimmed it with a thumbnail.',
      'Cedar wick', 'She carried her lamp downhill first. Why walk toward the water?',
      'When forks look alike, remember pairs of turns instead of each one alone.'),
  ChapterRecord(3, 'Rootbound', 'Read the keeper’s water mark.',
      'The roots have split a measuring post. The water stands above its red '
      'band. The bell should already have emptied the lower streets.',
      'Water gauge', 'Under the red band: WHEN THE BELL RINGS, THE LOCKS DROP.',
      'Every third correct crossing anchors a checkpoint. A wrong door costs one life.'),
  ChapterRecord(4, 'Violet Veil', 'Find the name beneath the wax.',
      'A wax seal clings to the silent bell’s service hatch. Its thumbprint '
      'is small, with the old burn Ori knows from the keeper’s hand.',
      'Broken seal', 'No one stole the sound. The keeper reached into the mechanism herself.',
      'Read which branches end early. Keep the route that reaches the exit.'),
  ChapterRecord(5, 'Hollow Spire', 'Trace the silent hammer.',
      'A strip of wool hangs from the hammer. The keeper used to wrap that '
      'red scarf around Ori’s ears on winter mornings.',
      'Red wool', 'The scarf kept the hammer quiet. Had it rung, iron would have fallen across the boats.',
      'Use your three knots on the opening sequence; they are notes you write, not hints.'),
  ChapterRecord(6, 'Echo Pool', 'Lift the brass cradle.',
      'Two sets of prints lead into the pool. Only one comes out. A little '
      'brass cradle turns slowly in the spillway.',
      'Bell cradle', 'The keeper moved the clapper to the ferry crossing. A warning could still travel by hand.',
      'Watch the compass, not Ori’s shoulders. North stays north when the camera follows.'),
  ChapterRecord(7, 'Twilight Run', 'Bring the tally to the quay.',
      'Six strokes cut the tally board. Beside the seventh there is only a '
      'wet thumbprint. One boat has not come through.',
      'Ferry tally', 'On the back, a note for Ori: DO NOT RING UNTIL YOU SEE THE SEVENTH.',
      'After a mistake, the route returns to the last anchor. Replay only the missing section.'),
  ChapterRecord(8, 'Ember Steps', 'Find the boat beyond the smoke.',
      'A lantern moves against the current. Under it, the keeper pulls a '
      'ferry along a rope, hand over hand.',
      'Rescue line', 'The seventh boat is heavy. A dozen shoes stand neatly on its gunwale.',
      'Memorize the first three crossings as a phrase, then study the remaining corners.'),
  ChapterRecord(9, 'Cinder Grove', 'Carry the clapper uphill.',
      'The boat touches stone. The keeper puts a cold piece of bronze in '
      'Ori’s hands. She stays with the passengers.',
      'Bronze clapper', 'One end is polished by years of ringing. It fits the hollow of Ori’s palm.',
      'Safe doors still look like dead ends from here. Trust the turns you studied.'),
  ChapterRecord(10, 'Star Vault', 'Thread the upper bell rope.',
      'Through a crack in the tower floor Ori can see six lanterns, then '
      'one more. The last boat has crossed the lock.',
      'Spliced rope', 'Seven lanterns burn below. The lower ward is empty.',
      'Five seconds is short. Study mode in settings lets you read the map without a timer.'),
  ChapterRecord(11, 'The Last Gate', 'Ring the bell for home.',
      'The rope passes one final gate before it reaches the wheel. Below '
      'it, the keeper raises her lamp. This is the turn she saved for Ori.',
      'The city’s bell', 'The clapper strikes. The locks drop on empty water.',
      'Follow the whole route. The last crossing, not a button, earns the final imprint.'),
];
