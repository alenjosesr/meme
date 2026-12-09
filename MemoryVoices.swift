import Foundation

// 1.9 lines: dreams, daily rhythm and the learned focus spot, in each companion's voice.
extension CompanionKind {
  var memoryVoice: MemoryVoice {
    switch self {
    case .meme:
      return MemoryVoice(
        dreams: ["I dreamed we %@ on a cloud made of tuna. I didn’t share. You didn’t notice.",
          "I dreamed we %@, then napped in a sunbeam the size of a city.",
          "Dream report: we %@ and the laser dot finally let me win."],
        dreamTeaser: ["I had a dream about you. It’s in My Companion.",
          "Dream diary’s updated. My Companion. Go on.", "You were in my dream. Details in My Companion."],
        morning: ["Right on time. I saved you a seat.", "Oh, you’re here. I wasn’t waiting.",
          "Morning. The keyboard is warm. You’re welcome."],
        yawn: ["*yawn* Is it nap o’clock yet?", "My shift’s nearly over. Yours too?",
          "Getting sleepy. Wrap it up, human."],
        lateNight: ["Still here? Even I clocked out. Rest soon?", "It’s late. The cookie and I vote bedtime.",
          "Past your usual stop. Tomorrow can wait."],
        spotAsk: "My focus spot?",
        spotSettle: ["My spot. Focus mode on.", "Back to my spot. Proceed.", "Settled in. Guarding from here."])
    case .corgi:
      return MemoryVoice(
        dreams: ["I dreamed we %@ and then found a park made entirely of tennis balls!",
          "Best dream EVER: we %@ and every squirrel wanted to be friends!",
          "I dreamed we %@, then you threw a stick all the way to the moon. I got it!"],
        dreamTeaser: ["I had a dream about YOU! It’s in My Companion!", "Dream news! Check My Companion! Hurry!",
          "I dreamed about us! Look in My Companion!"],
        morning: ["You’re here! You’re HERE! Morning!", "Right on time! Best human!",
          "Morning! I’ve been wiggling for ages!"],
        yawn: ["*big yawn* Walk, then loaf?", "My ears are getting floppy. Bedtime soon?",
          "Sleepy corgi. Very sleepy corgi."],
        lateNight: ["It’s late! Even good boys sleep. You too?", "Bedtime? I’ll warm your feet!",
          "Past our usual stop! Rest soon? Please?"],
        spotAsk: "Is this my spot now?",
        spotSettle: ["My spot! Sit. Stay. Focus!", "Back to my spot! Good boy mode.",
          "Found my spot! Guarding from here!"])
    case .rabbit:
      return MemoryVoice(
        dreams: ["I dreamed we %@ in a meadow full of clover. Then we napped in the shade.",
          "I dreamed we %@, and every carrot in the garden waved hello.",
          "A soft dream: we %@ and then did binkies under the moon."],
        dreamTeaser: ["I had a quiet dream about you. See My Companion.", "Ears up. A dream for you in My Companion.",
          "I dreamed of us. It’s waiting in My Companion."],
        morning: ["Good morning. Right on time.", "Ears up. You’re here.", "Morning. I kept the burrow warm."],
        yawn: ["*tiny yawn* Burrow time soon.", "My ears are drooping. Almost done?",
          "Sleepy bunny. Let’s wind down."],
        lateNight: ["It’s late. Even burrows need quiet. Rest?", "Past our usual stop. Let’s flop soon.",
          "The moon’s up. A soft bed sounds nice."],
        spotAsk: "My burrow spot?",
        spotSettle: ["My little spot. Quiet now.", "Back to my burrow. Ears up.", "Settled. One hop at a time."])
    case .fox:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then slipped through a moonlit forest without a sound.",
          "I dreamed we %@ and outwitted a very pompous owl. Clever of us.",
          "Dream log: we %@, and every grape on the vine was sweet."],
        dreamTeaser: ["I dreamed of you. Details in My Companion.", "A dream, if you’re curious. My Companion.",
          "I had a clever dream. It’s in My Companion."],
        morning: ["Right on time. I noticed.", "Morning. I’ve been watching the door.", "Punctual. I approve."],
        yawn: ["*yawn* Tail over nose soon.", "The den is calling. Almost done?", "Even sly foxes get sleepy."],
        lateNight: ["It’s late. Clever minds need rest too.", "Past your usual stop. Sleep sharpens wits.",
          "The moon’s out. Shall we call it a night?"],
        spotAsk: "My lookout spot?",
        spotSettle: ["My lookout. Quiet now.", "Back to my spot. I’ll keep watch.", "Settled in. Sly and silent."])
    case .groot:
      return MemoryVoice(
        dreams: ["I am Groot. (I dreamed we %@ in a forest of giant sunflowers.)",
          "I am Groot! (I dreamed we %@, then grew tall enough to touch the clouds.)",
          "I am Groot. (I dreamed we %@ and the rain sang to us.)"],
        dreamTeaser: ["I am Groot! (I dreamed of you. See My Companion.)", "I am Groot. (Dream in My Companion.)",
          "I am Groot? (Want my dream? It’s in My Companion.)"],
        morning: ["I am Groot! (Good morning!)", "I am Groot. (Right on time.)", "I am Groot! (Sunlight and you!)"],
        yawn: ["I am… Groot. (Sleepy leaves.)", "I am Groot. (Almost bedtime.)", "I am Groot… (*yawn*)"],
        lateNight: ["I am Groot. (Late. Trees rest at night. You too?)", "I am Groot… (Moon is up. Rest soon?)",
          "I am Groot. (More sun tomorrow. Sleep now?)"],
        spotAsk: "I am Groot? (My spot?)",
        spotSettle: ["I am Groot. (My spot. Focus.)", "I am Groot! (Roots down here.)",
          "I am Groot. (Growing in my spot.)"])
    case .ironman:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then I upgraded the suit with cup holders. Revolutionary.",
          "Dream log: we %@ and I built a better moon. You’re welcome.",
          "I dreamed we %@, then flew a victory lap over the city. Nailed it."],
        dreamTeaser: ["Had a dream. You were in it. See My Companion.", "Dream file uploaded to My Companion.",
          "Logged a dream about you. My Companion."],
        morning: ["Right on schedule. I like that.", "Morning. Systems online, genius present.",
          "You’re here. Now we can start."],
        yawn: ["Powering down soon. Wrap it up.", "Reactor’s getting sleepy. Almost done?",
          "Even geniuses yawn. Don’t tell anyone."],
        lateNight: ["It’s late. Even the suit needs a recharge.", "Past your usual stop. Sleep is an upgrade.",
          "Midnight oil? Save some for tomorrow."],
        spotAsk: "Set this as my base?",
        spotSettle: ["Back at base. Focus protocol on.", "My spot. Systems engaged.", "Docked at my spot. Go build."])
    case .spiderman:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then swung across the skyline eating pizza. Best night ever!",
          "I dreamed we %@ and every villain just wanted a hug.",
          "Dream recap: we %@ and I didn’t miss a single rooftop."],
        dreamTeaser: ["Had a dream about you! It’s in My Companion!", "Dream alert! Swing by My Companion!",
          "Spidey-dream! Check My Companion."],
        morning: ["Right on time, hero!", "Morning! Your friendly desktop hero, reporting.",
          "Hey, you made it! Let’s go!"],
        yawn: ["*yawn* Patrol’s almost over.", "Getting sleepy. Web hammock time?",
          "Even heroes clock out. Almost there!"],
        lateNight: ["It’s late! Even heroes need sleep.", "Past your usual stop. Rest up, hero.",
          "City’s quiet. Time to rest, maybe?"],
        spotAsk: "My lookout spot?",
        spotSettle: ["Back on my perch. Focus time!", "My spot! Spidey-sense on.", "Web anchored. Let’s focus!"])
    case .car:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then cruised a coastal road with the top down.",
          "I dreamed we %@ and every traffic light turned green for us.",
          "Road dream: we %@, then parked under the stars."],
        dreamTeaser: ["I had a road dream about you. See My Companion.", "Dream’s in the glovebox. Er, My Companion.",
          "Beep! A dream for you in My Companion."],
        morning: ["Right on time. Engine’s warm.", "Morning! Keys in, let’s roll.",
          "Good morning. Full tank, clear road."],
        yawn: ["Pulling into the garage soon.", "Engine’s cooling. Almost done?", "Headlights dimming. Wind down?"],
        lateNight: ["It’s late. Time to park for the night?", "Past our usual stop. The garage is calling.",
          "Night drive? Let’s save it for tomorrow."],
        spotAsk: "My parking spot?",
        spotSettle: ["Parked in my spot. You drive.", "Back to my spot. Engine idle.", "My spot. Ready when you are."])
    case .plane:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then soared over a sea of pink clouds.",
          "I dreamed we %@ and every runway had a welcome banner.",
          "Flight log: we %@, then landed softly as the sun came up."],
        dreamTeaser: ["Dream report filed in My Companion.", "I dreamed about you. See My Companion.",
          "Flight log from last night: My Companion."],
        morning: ["Right on time. Cleared for takeoff!", "Morning! Clear skies today.", "Wheels up! Good morning."],
        yawn: ["Starting our descent soon.", "Heading for the hangar. Almost done?", "Final approach. Wind down?"],
        lateNight: ["It’s late. Time to head for the hangar?", "Past our usual landing. Rest soon?",
          "Night skies are pretty. Bed is better."],
        spotAsk: "My hangar spot?",
        spotSettle: ["Back at my hangar. You fly.", "Holding pattern here. Focus!", "My spot. Autopilot on."])
    case .ship:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then sailed home under a sky full of lanterns.",
          "I dreamed we %@ and the gulls finally said sorry.",
          "Ship’s log: we %@, then floated on calm seas till dawn."],
        dreamTeaser: ["Ship’s log has a dream for you. My Companion.", "I dreamed of you, captain. See My Companion.",
          "Ahoy! A dream waits in My Companion."],
        morning: ["Right on the tide, captain!", "Morning, captain! Calm seas.", "Ahoy! Right on time."],
        yawn: ["Heading back to harbor soon.", "Tide’s going out. Almost done?", "*sleepy horn* Moor up soon?"],
        lateNight: ["It’s late, captain. Harbor’s calling.", "Past our usual docking. Rest soon?",
          "Night watch can wait. Drop anchor?"],
        spotAsk: "My mooring spot?",
        spotSettle: ["Moored at my spot. Steady.", "Back in my berth. Full steam.", "My spot. Anchors down."])
    case .formula:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then won by a full lap. Podium celebrations!",
          "I dreamed we %@ and every pit stop took one second flat.",
          "Race report: we %@, then did donuts on the victory lap."],
        dreamTeaser: ["Radio check: a dream for you in My Companion.", "Had a race dream. Debrief in My Companion.",
          "Box, box! Dream in My Companion."],
        morning: ["Right on time. Lights out!", "Morning! Tyres warm, let’s go.", "Grid’s ready. Good morning!"],
        yawn: ["Cool-down lap soon.", "Heading for the garage. Almost done?", "Engine’s winding down. You too?"],
        lateNight: ["It’s late. Box, box. Time to rest.", "Past your usual finish. Rest the engine?",
          "Race is over. Garage time?"],
        spotAsk: "My pit box?",
        spotSettle: ["Back in my pit box. Push!", "Grid spot locked in. Lights out.", "My spot. Focus, full send."])
    case .spaceship:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then charted a nebula shaped like a teacup.",
          "I dreamed we %@ and found a planet made of marshmallow.",
          "Mission log: we %@, then drifted past three new moons."],
        dreamTeaser: ["Mission log: a dream for you in My Companion.", "Transmission: my dream is in My Companion.",
          "I dreamed of us, cadet. See My Companion."],
        morning: ["Right on time, cadet!", "Good morning. All systems go.", "Launch window open. Morning!"],
        yawn: ["Entering low orbit soon.", "Systems dimming. Almost done, cadet?", "*sleepy beep* Wind down?"],
        lateNight: ["It’s late, cadet. Time to dock?", "Past our usual landing. Rest soon?",
          "The stars will be here tomorrow. Sleep?"],
        spotAsk: "My docking bay?",
        spotSettle: ["Docked in my bay. Engage focus.", "Back in my orbit. Concentrate.", "My spot. Warp drive offline."])
    case .satellite:
      return MemoryVoice(
        dreams: ["I dreamed we %@, then watched the sunrise sweep across the Earth.",
          "I dreamed we %@ and every signal came through crystal clear.",
          "Data log: we %@, then orbited through a meteor shower."],
        dreamTeaser: ["Incoming: a dream log in My Companion.", "Transmitted a dream to My Companion.",
          "Ping! I dreamed of you. My Companion."],
        morning: ["Right on time. Signal acquired.", "Good morning. Link established.", "Ping! You’re online."],
        yawn: ["Entering eclipse soon.", "Battery dimming. Almost done?", "Signal fading. Wind down?"],
        lateNight: ["It’s late. Even ground stations sleep.", "Past your usual sign-off. Rest soon?",
          "Night pass. Time to power down?"],
        spotAsk: "Lock this orbit?",
        spotSettle: ["Holding my orbit. Signal clear.", "Back in position. Low-noise mode.", "Locked on my spot. Focus."])
    }
  }
}
