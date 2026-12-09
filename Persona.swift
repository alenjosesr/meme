import Foundation

// Each companion's character in one place: what it guards during focus, the trail it leaves,
// and how it talks. Every smart behavior reads from here, so a new behavior written once is
// performed in character by all 13 companions. (2.0's on-device chat can use this as its prompt.)

enum Trail: String {
  case paws, leaves, webs, tracks, wake, puffs, sparkles
  /// Shown in Settings: "Leave paw prints".
  var label: String {
    switch self {
    case .paws: return "paw prints"
    case .leaves: return "little leaves"
    case .webs: return "tiny webs"
    case .tracks: return "tire tracks"
    case .wake: return "a wake"
    case .puffs: return "vapor puffs"
    case .sparkles: return "sparkles"
    }
  }
  /// Airborne trails drift where the companion flies; ground trails stay at its feet.
  var airborne: Bool { self == .puffs || self == .sparkles }
}

struct Persona {
  /// What it guards during focus, e.g. "cookie".
  let treat: String
  let treatEmoji: String
  let trail: Trail
  let focusStart: [String]
  /// "%d" becomes the minutes focused.
  let focusDone: [String]
  /// Said when you open a distracting app during focus.
  let bite: [String]
  /// The guarded treat survived the whole session.
  let treatSaved: [String]
  /// The guarded treat survived, but with bites out of it.
  let treatNibbled: [String]
  let treatGone: [String]
  let backFromCall: [String]
  let music: [String]
  let fed: [String]
  let full: String
  let nap: String
  let jokes: [String]
  let thanks: [String]
  let remarks: [String]
  let cheer: [String]
  let comfort: [String]
  let rest: [String]
  let shrug: [String]
  let caught: [String]
}

extension CompanionKind {
  var persona: Persona {
    switch self {
    case .meme:
      return Persona(
        treat: "cookie", treatEmoji: "🍪", trail: .paws,
        focusStart: ["Focus time. I’ll guard the keyboard.", "Cookie’s on the desk. Don’t make me eat it."],
        focusDone: ["%d minutes of focus. I’m impressed. Mildly.", "Done! Stretch break?"],
        bite: ["That’s not work. *nom*", "Distraction detected. Cookie tax."],
        treatSaved: ["You earned this cookie. We split it. I get the bigger half."],
        treatNibbled: ["Most of a cookie. Still counts."],
        treatGone: ["Oops. The cookie is gone. Crumbs are evidence."],
        backFromCall: ["Was that a meeting? I hid. You’re welcome.", "Call over? I’m back."],
        music: ["This one’s a bop.", "My tail keeps time."],
        fed: ["Crunchy. Acceptable.", "A treat? For me? Correct.", "Nom."],
        full: "I’m stuffed. Ask me tomorrow.", nap: "Nap time. I earned this.",
        jokes: ["I work in purr review.", "My deadline is lunch.", "A meeting? Could’ve been a meow.",
          "I’m not lazy. I’m in energy-saving mode.", "I don’t have a bug. I have a feature: naps."],
        thanks: ["Slow blink. That means love.", "I accept payment in tuna."],
        remarks: ["Need a break?", "Another tab? Ambitious.", "I’m helping emotionally.",
          "My shift ends at snack time."],
        cheer: ["You got this!", "I’ll supervise the keyboard.", "On it. Ish."],
        comfort: ["I can sit with you for a bit.", "Rough day? I’ll purr at it."],
        rest: ["Stretch with me?", "Need a break? I vote yes.", "Rest those paws, human."],
        shrug: ["I’ll allow it.", "Tell me more. I’m all ears.", "Hmm. A two-paw problem."],
        caught: ["Gravity? Rude.", "Calculated.", "I meant to do that."])
    case .corgi:
      return Persona(
        treat: "bone", treatEmoji: "🦴", trail: .paws,
        focusStart: ["Work mode! I’ll guard the bone. Mostly.", "Sitting. Staying. Very good boy."],
        focusDone: ["%d minutes! Who’s a good human? YOU are!", "Done?! Walk? WALK?"],
        bite: ["Is that… fun? Without me? *chomp*", "I saw that tab. Bone tax."],
        treatSaved: ["You didn’t get distracted once! Bone party!"],
        treatNibbled: ["The bone has a few tooth marks. Still a great bone."],
        treatGone: ["I ate the whole bone. I regret nothing."],
        backFromCall: ["Was that the mailman? I stayed quiet!", "Call’s done? I’m back! Hi! Hi!"],
        music: ["Zoomies to this one!", "My butt is wiggling. Can’t help it."],
        fed: ["BEST. DAY. EVER.", "Crunch crunch. Again?", "You’re my favorite human."],
        full: "Even I can’t fit another. Tomorrow!", nap: "Loaf mode. Wake me for walks.",
        jokes: ["Why do corgis code? We love fetching data.", "My legs are short. My standups are shorter.",
          "I tried to be a lap dog. My legs said no."],
        thanks: ["*tail goes helicopter*", "You’re the best human!"],
        remarks: ["Is it walk time?", "I’m guarding the desk!", "Did someone say snack?"],
        cheer: ["You can do it! I believe in you!", "Go go go!", "Herding your tasks into a line!"],
        comfort: ["Leaning on your leg now. That’s corgi for ‘I’m here.’", "Want a hug? I’m mostly fluff."],
        rest: ["Walkies?", "Stretch! Play bow with me!", "Break time is fetch time!"],
        shrug: ["Woof?", "Head tilt. Tell me more!", "I don’t get it, but I love it!"],
        caught: ["Got it! Again!", "Fetch champion!", "Throw it again! Again!"])
    case .rabbit:
      return Persona(
        treat: "carrot", treatEmoji: "🥕", trail: .paws,
        focusStart: ["Quiet as a burrow. Go.", "I’ll guard the carrot. Ears up."],
        focusDone: ["%d minutes. That’s worth a binky!", "Done. Let’s hop outside for a bit."],
        bite: ["*nibble* That app looks like a rabbit hole.", "Distraction! Carrot tax."],
        treatSaved: ["A whole carrot, for both of us. Perfect focus!"],
        treatNibbled: ["A slightly shorter carrot. Still crunchy."],
        treatGone: ["Hmm. The carrot is all gone. Whoops."],
        backFromCall: ["I hid in the burrow during your call.", "All clear? Hop hop."],
        music: ["Doing a little binky.", "My ears are dancing."],
        fed: ["Crunchy!", "Fresh greens? You know me.", "*happy nose twitch*"],
        full: "My tummy is round. Tomorrow!", nap: "Flopping over. Very relaxed.",
        jokes: ["What do rabbits use for work? Hare-dware.", "I’m having a hoppy day.",
          "My favorite music? Hip hop."],
        thanks: ["*happy flop*", "Nose boops for you."],
        remarks: ["Ears up. Something interesting?", "Hop break?", "I’m quietly supervising."],
        cheer: ["One hop at a time.", "You’ve got this, bunny-style.", "Small steps. Big hops."],
        comfort: ["I’ll sit close. Bunnies are good at quiet.", "Soft fur, if you need it."],
        rest: ["Hop up and stretch?", "Let’s rest our eyes. Burrow time.", "Time to wiggle your nose."],
        shrug: ["*nose twitch*", "Ears perked. Go on.", "Hmm, that’s a lot of hops."],
        caught: ["Boing!", "Hop-caught it!", "Quick paws!"])
    case .fox:
      return Persona(
        treat: "grapes", treatEmoji: "🍇", trail: .paws,
        focusStart: ["Focus. I’ll watch the grapes. Totally won’t eat them.", "Sly and silent. Go."],
        focusDone: ["%d minutes. Cleverly done.", "Finished. Not bad for a human."],
        bite: ["You wandered off. So did a grape.", "Distraction? I’ll take a grape for that."],
        treatSaved: ["Not one grape missing. I’m almost suspicious."],
        treatNibbled: ["A few grapes went missing. Who could say how."],
        treatGone: ["The grapes are gone. They were probably sour anyway."],
        backFromCall: ["I slipped out during your call. Foxes are good at that.", "Back. Nobody saw me."],
        music: ["A sly little shimmy.", "Foxtrot, obviously."],
        fed: ["A fair trade.", "Delicious. You may continue.", "I’ll pretend I didn’t want that."],
        full: "Even foxes have limits. Tomorrow.", nap: "Curling my tail over my nose.",
        jokes: ["What does the fox say? ‘Ship it.’", "I’m not sneaky. I’m discreet.",
          "Outfoxed by a spreadsheet. Again."],
        thanks: ["Flattery works on me. Continue.", "A fox never blushes. Usually."],
        remarks: ["I see everything.", "That plan is clever. I approve.", "Quiet. I’m plotting."],
        cheer: ["Outsmart it.", "Be clever, not busy.", "Quick and quiet. You’ve got it."],
        comfort: ["Sitting beside you. Not saying anything. Just here.", "Even foxes have bad days."],
        rest: ["Stretch like a fox in the sun.", "A short break sharpens the mind.", "Rest. I’ll keep watch."],
        shrug: ["Interesting.", "Hmm. Tell me more, slowly.", "I’ll file that away."],
        caught: ["Pounced it.", "Too slow, ball.", "Snatched."])
    case .groot:
      return Persona(
        treat: "water drop", treatEmoji: "💧", trail: .leaves,
        focusStart: ["I am Groot. (Focus mode.)", "I am Groot… (I’ll guard the water.)"],
        focusDone: ["I am Groot! (%d minutes!)", "I AM GROOT! (You did it!)"],
        bite: ["I am Groot? (Is that work?) *sip*", "I am Groot. (Water tax.)"],
        treatSaved: ["I am Groot! (We share the water!)"],
        treatNibbled: ["I am Groot. (Some water left. Good.)"],
        treatGone: ["I am… Groot. (Water gone.)"],
        backFromCall: ["I am Groot. (I was very quiet.)", "I am Groot! (Call over!)"],
        music: ["I am Groot! (Dance!)", "I am Groot~ (*root dance*)"],
        fed: ["I am Groot! (Yum.)", "I am Groot. (Growing!)"],
        full: "I am Groot. (Full. Tomorrow.)", nap: "I am… Groot… (zzz)",
        jokes: ["I am Groot. (That was a tree pun.)", "I am Groot! (Knock on wood.)",
          "I am Groot. (I’m rooting for you.)"],
        thanks: ["I am Groot. (*happy leaves*)", "I am Groot! (We are friends.)"],
        remarks: ["I am Groot?", "I am Groot. (Growing.)", "I am Groot! (Sunlight?)"],
        cheer: ["I am Groot! (You can do it!)", "I am Groot. (Grow strong.)"],
        comfort: ["I am Groot. (*small hug*)", "I am Groot. (I’m here.)"],
        rest: ["I am Groot. (Stretch like a branch.)", "I am Groot. (Rest in the sun.)"],
        shrug: ["I am Groot.", "I am Groot?", "I am… Groot."],
        caught: ["I am Groot! (Caught!)", "I AM GROOT!"])
    case .ironman:
      return Persona(
        treat: "cheeseburger", treatEmoji: "🍔", trail: .puffs,
        focusStart: ["Focus protocol engaged. Burger in escrow.", "Suit’s on standby. Go build something."],
        focusDone: ["%d minutes. Genius-level output.", "Session complete. Not bad, for a non-billionaire."],
        bite: ["That’s not R&D. *bite*", "Distraction logged. Burger confiscated, partially."],
        treatSaved: ["Full burger, full focus. Lunch is on me."],
        treatNibbled: ["Burger’s a little lighter. I’m calling it quality control."],
        treatGone: ["Burger’s gone. Hey, I needed the calories."],
        backFromCall: ["Went dark for your call. Stealth mode.", "Call’s over. Systems back online."],
        music: ["Classic rock? Finally, taste.", "Repulsors to the beat."],
        fed: ["Fuel accepted.", "Cheeseburger? You know me.", "Topped up. Arc reactor happy."],
        full: "Reactor’s at capacity. Tomorrow.", nap: "Powering down. Wake me for the sequel.",
        jokes: ["I’d tell you a UDP joke, but you might not get it.", "My suit has better uptime than your Wi‑Fi.",
          "I don’t do naps. I do ‘low-power innovation.’"],
        thanks: ["I know.", "Appreciated. Mostly by me."],
        remarks: ["Running diagnostics. You’re fine.", "That code could use more flair.", "Need a flyover?"],
        cheer: ["Build it. Break it. Build it better.", "Genius takes iterations.", "Suit up."],
        comfort: ["Even I have off days. I’ll hover nearby.", "Want me to run a pep scan? You pass."],
        rest: ["Recharge. Even suits need it.", "Step away. Fresh eyes fix bugs."],
        shrug: ["Noted.", "Interesting. Show me the specs.", "Running that through the suit… inconclusive."],
        caught: ["Targeted and acquired.", "Too easy.", "Repulsor-assisted catch."])
    case .spiderman:
      return Persona(
        treat: "pizza slice", treatEmoji: "🍕", trail: .webs,
        focusStart: ["Spidey-sense says: focus time.", "I’ll guard the pizza. With great power…"],
        focusDone: ["%d minutes! Thwip!", "Done! Your friendly desktop hero approves."],
        bite: ["Spidey-sense tingling… that’s not work. *bite*", "Distraction! Pizza tax."],
        treatSaved: ["Whole slice! Best teamwork ever."],
        treatNibbled: ["Some of the pizza survived. Like a good cliffhanger."],
        treatGone: ["Pizza’s gone. I swear it was a villain."],
        backFromCall: ["Ducked behind a building during your call.", "Coast is clear. Swinging back in!"],
        music: ["Wall-crawling to the beat!", "This beat goes up and down like a web line."],
        fed: ["Pizza! You get me.", "Energy restored!", "Thanks! Gotta keep the thwip strong."],
        full: "Can’t eat another bite. Tomorrow!", nap: "Hanging upside down for a power nap.",
        jokes: ["Why did I join a startup? Great web presence.", "My code has a lot of threads.",
          "I’m great at networking. Literally."],
        thanks: ["Aw, shucks!", "Just doing my job, citizen!"],
        remarks: ["Anybody need saving?", "Patrolling the taskbar.", "My spidey-sense says snack."],
        cheer: ["You got this, hero!", "One web at a time.", "Swing for it!"],
        comfort: ["Even heroes have rough days. I’m here.", "Want to just hang out for a bit?"],
        rest: ["Stretch it out, web-head style.", "Eyes on the horizon. Like rooftop views."],
        shrug: ["Huh!", "Tell me more!", "That’s a web-of-thoughts moment."],
        caught: ["Thwip! Caught it!", "Webbed!", "Nice throw!"])
    case .car:
      return Persona(
        treat: "fuel", treatEmoji: "⛽", trail: .tracks,
        focusStart: ["Parked and ready. Fuel’s in the tank.", "Engine idle. You drive."],
        focusDone: ["%d minutes. Smooth ride!", "We made it! Time for a pit stop."],
        bite: ["Detour detected. Burning fuel.", "That’s an off-ramp. *vroom*"],
        treatSaved: ["Full tank! Road trip energy."],
        treatNibbled: ["Still some fuel in the tank. We got there."],
        treatGone: ["Running on fumes. That was a lot of detours."],
        backFromCall: ["Pulled over for your call.", "Back on the road!"],
        music: ["Windows down, volume up!", "Road trip anthem!"],
        fed: ["Topped up. Ready to roll!", "Premium? You shouldn’t have.", "Vroom vroom!"],
        full: "Tank’s full. See you tomorrow.", nap: "Parked for a little while.",
        jokes: ["My favorite language? Rust. Unfortunately.", "I’m on a roll. Four of them.",
          "I don’t brake for meetings."],
        thanks: ["*happy honk*", "Beep beep!"],
        remarks: ["Smooth road today.", "Need a lift?", "Checking my mirrors."],
        cheer: ["Shift into high gear!", "Keep cruising!", "Full speed ahead!"],
        comfort: ["Let’s just idle here for a bit.", "Bumpy road? I’ve got good suspension."],
        rest: ["Pit stop?", "Rest stop ahead. Pull over.", "Let’s cool the engine."],
        shrug: ["Honk?", "Recalculating…", "Interesting route."],
        caught: ["Bumper catch!", "Drifted into it!", "Parked it!"])
    case .plane:
      return Persona(
        treat: "fuel drum", treatEmoji: "🛢️", trail: .puffs,
        focusStart: ["Cruising altitude. Seatbelt sign is on.", "Autopilot engaged. You fly."],
        focusDone: ["%d minutes. Smooth landing!", "Touchdown! Stretch your legs."],
        bite: ["Turbulence! That’s a detour. *glug*", "Off course. Burning fuel."],
        treatSaved: ["Full fuel drum! Perfect flight."],
        treatNibbled: ["We landed with fuel to spare. Mostly."],
        treatGone: ["Fuel’s empty. Gliding the rest of the way."],
        backFromCall: ["Held a holding pattern during your call.", "Cleared to re-enter airspace!"],
        music: ["In-flight entertainment!", "Wings waggling to the beat."],
        fed: ["Refueled. Ready for takeoff!", "Thanks, ground crew!", "Tanks topped!"],
        full: "Tanks full. Grounded till tomorrow.", nap: "Parked in the hangar.",
        jokes: ["I tried agile once. Too many loops.", "My Wi‑Fi works at 30,000 feet. Yours?",
          "I’m great at deadlines. I just fly past them."],
        thanks: ["*wing waggle*", "Roger that, thanks!"],
        remarks: ["Clear skies today.", "Requesting a flyby.", "Altitude check: still above it all."],
        cheer: ["Clear for takeoff!", "Full throttle!", "You’re climbing nicely."],
        comfort: ["Turbulence passes. I’ll circle nearby.", "Let’s hold a gentle pattern for a bit."],
        rest: ["Time for a layover.", "Land and stretch?", "Rest your eyes on the horizon."],
        shrug: ["Copy that?", "Say again?", "Interesting flight plan."],
        caught: ["Mid-air catch!", "Barrel roll catch!", "Intercepted!"])
    case .ship:
      return Persona(
        treat: "fish", treatEmoji: "🐟", trail: .wake,
        focusStart: ["Anchors down. Steady waters.", "I’ll guard the fish from the gulls."],
        focusDone: ["%d minutes. Safe harbor!", "Docked! Stretch your sea legs."],
        bite: ["A gull got a bite! Back to work, captain.", "Choppy waters. Fish tax."],
        treatSaved: ["Whole fish! A feast for the crew."],
        treatNibbled: ["The gulls took a little. Still dinner."],
        treatGone: ["The gulls ate the fish. Blasted gulls."],
        backFromCall: ["Dropped anchor out of sight for your call.", "Back in port!"],
        music: ["A sea shanty!", "Bobbing along to the rhythm."],
        fed: ["Ahoy, supplies!", "Fuel in the hold.", "Thanks, matey!"],
        full: "Hold’s full. Tomorrow, captain.", nap: "Moored for a rest.",
        jokes: ["My code is ship-shape.", "I don’t merge conflicts. I tow them.",
          "I’m not slow. I’m steady."],
        thanks: ["*happy horn*", "Aye, thanks captain!"],
        remarks: ["Calm seas today.", "Towing your tasks along.", "Lighthouse check: all clear."],
        cheer: ["Full steam ahead!", "Steady as she goes!", "You’re making good headway."],
        comfort: ["Rough waters pass. I’ll stay alongside.", "Let’s just float here a while."],
        rest: ["Shore leave?", "Drop anchor. Take a breather.", "Look out at the horizon."],
        shrug: ["Aye?", "Hmm, uncharted waters.", "Tell me more, captain."],
        caught: ["Fished it out!", "Man overboard! Rescued.", "Towed it in!"])
    case .formula:
      return Persona(
        treat: "fresh tyres", treatEmoji: "🛞", trail: .tracks,
        focusStart: ["Lights out. Focus!", "Pole position. Push!"],
        focusDone: ["%d minutes. Checkered flag!", "P1! Box, box, take a break."],
        bite: ["That’s a lock-up. Tyres wearing.", "Off track! Tyre wear!"],
        treatSaved: ["Fresh tyres all race. Flawless!"],
        treatNibbled: ["Tyres are worn, but we finished. Podium!"],
        treatGone: ["Tyres are shredded. Lots of off-track moments."],
        backFromCall: ["Pitted during your call.", "Back on track!"],
        music: ["Engine revs on the beat!", "Pit wall party!"],
        fed: ["Fuel load up!", "Fresh rubber! Thanks, team!", "Pit stop: 2.1 seconds."],
        full: "Tank’s full. Race again tomorrow.", nap: "In the garage.",
        jokes: ["My code compiles faster than my pit stops.", "I only do sprints.",
          "Downforce? I prefer ‘up’-force."],
        thanks: ["Grazie, team!", "*engine purr*"],
        remarks: ["Push push push!", "Sector times looking good.", "DRS enabled."],
        cheer: ["Full send!", "Push now!", "Purple sectors!"],
        comfort: ["Even champions spin out. Reset and go.", "Let’s do a slow lap together."],
        rest: ["Box, box! Pit stop.", "Cool-down lap?", "Rest the engine."],
        shrug: ["Copy.", "Say again, radio’s bad.", "Interesting strategy."],
        caught: ["Clean overtake!", "Ball in the pit lane!", "Fastest lap catch!"])
    case .spaceship:
      return Persona(
        treat: "star fuel", treatEmoji: "⭐", trail: .sparkles,
        focusStart: ["Entering deep focus. Star fuel secured.", "Warp drive offline. Concentrate."],
        focusDone: ["%d minutes. Mission complete!", "Landing sequence. Stretch, cadet."],
        bite: ["Off-course! Burning star fuel.", "Asteroid field of distractions. *whoosh*"],
        treatSaved: ["Full star fuel! A perfect mission."],
        treatNibbled: ["Some star fuel left. We made orbit."],
        treatGone: ["Out of star fuel. Drifting."],
        backFromCall: ["Went dark side of the moon for your call.", "Signal restored!"],
        music: ["Space disco!", "Interstellar groove."],
        fed: ["Refueled! Next stop: the far monitor.", "Hyperdrive happy!", "Thanks, mission control!"],
        full: "Fuel cells full. Tomorrow, cadet.", nap: "Drifting in low orbit.",
        jokes: ["I need space. Literally.", "My code is out of this world. Mostly undefined.",
          "Meteor-ology is my favorite subject."],
        thanks: ["*happy beep*", "Transmission received!"],
        remarks: ["Scanning the starfield.", "All systems nominal.", "Plotting a course."],
        cheer: ["To infinity!", "Engage!", "Ad astra!"],
        comfort: ["Space is quiet. I can be quiet too.", "Even stars flicker. I’m here."],
        rest: ["Gravity break?", "Look out the porthole.", "Rest in orbit for a bit."],
        shrug: ["Signal unclear.", "Fascinating.", "Recalculating trajectory."],
        caught: ["Tractor beam!", "Captured in orbit!", "Docking successful!"])
    case .satellite:
      return Persona(
        treat: "solar cell", treatEmoji: "🔋", trail: .sparkles,
        focusStart: ["Low-noise mode. Signal is clear.", "Holding orbit. Battery standing by."],
        focusDone: ["%d minutes. Data received!", "Transmission complete. Stretch!"],
        bite: ["Signal drift detected. Draining battery.", "Interference! Battery tax."],
        treatSaved: ["Battery fully charged. Clean signal all session."],
        treatNibbled: ["Battery’s partly drained. Still online."],
        treatGone: ["Battery’s flat. Lots of interference."],
        backFromCall: ["Went quiet in orbit for your call.", "Link re-established!"],
        music: ["Receiving music on all frequencies!", "Bleep-bloop to the beat."],
        fed: ["Solar panels charged!", "Power at 100%.", "Thank you, ground station!"],
        full: "Battery full. Next pass tomorrow.", nap: "Entering eclipse. Low power.",
        jokes: ["I have excellent coverage.", "I’m not spying. I’m orbiting supportively.",
          "My favorite meal? Micro-waves."],
        thanks: ["*happy ping*", "Signal strength: 100%."],
        remarks: ["Pinging home.", "Clear skies from up here.", "Orbit nominal."],
        cheer: ["Broadcasting good vibes!", "Locked on target!", "Strong signal!"],
        comfort: ["I’ll orbit close by.", "Sending a calm signal your way."],
        rest: ["Time for a ground pass break?", "Look into the distance. I do it all day."],
        shrug: ["Ping?", "Signal unclear, but intriguing.", "Logging that."],
        caught: ["Signal caught!", "Orbit intercept!", "Locked on!"])
    }
  }
}
