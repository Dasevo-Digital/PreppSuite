import 'knowledge_check.dart';

/// What people actually believe, and what the guides say about it.
const knowledgeQuestionsEn = <KnowledgeQuestion>[
  KnowledgeQuestion(
    id: 'seizure-mouth',
    guideId: 'seizure',
    question:
        'Somebody is having a seizure. What do you put between the teeth?',
    answers: ['Nothing', 'A rolled-up cloth', 'A spoon'],
    correct: 0,
    because:
        'Put nothing in the mouth. Nothing. The tongue cannot be '
        'swallowed; broken teeth and broken fingers can happen.',
  ),
  KnowledgeQuestion(
    id: 'poisoning-vomit',
    guideId: 'poisoning',
    question: 'A child has swallowed something. Make them sick?',
    answers: [
      'No, and call the poison centre',
      'Yes, the sooner the better',
      'Only with salt water',
    ],
    correct: 0,
    because:
        'Do not make them vomit. With acids, alkalis and foaming '
        'agents the way back up does more harm than the way down.',
  ),
  KnowledgeQuestion(
    id: 'poisoning-milk',
    guideId: 'poisoning',
    question: 'Does a glass of milk help after a poisoning?',
    answers: [
      'No, it speeds the uptake of many poisons',
      'Yes, it lines the stomach',
      'Only for cleaning products',
    ],
    correct: 0,
    because: 'No milk. It speeds up the uptake of many poisons.',
  ),
  KnowledgeQuestion(
    id: 'hypothermia-rub',
    guideId: 'hypothermia',
    question: 'A chilled person: rub the arms and legs warm?',
    answers: [
      'No, wrap them up and let them warm slowly',
      'Yes, rubbing hard gets the circulation going',
      'Only the hands',
    ],
    correct: 0,
    because:
        'No hot water bottle, no fan heater, no hot bath, and do not rub '
        'arms and legs. That drives cold blood to the heart.',
  ),
  KnowledgeQuestion(
    id: 'burns-ice',
    guideId: 'burns',
    question: 'What do you cool a small burn with?',
    answers: [
      'Cool water, not ice-cold',
      'Ice cubes from the freezer',
      'Nothing, air is enough',
    ],
    correct: 0,
    because: 'No ice, no iced water. That does further damage.',
  ),
  KnowledgeQuestion(
    id: 'burns-large',
    guideId: 'burns',
    question: 'And with a large burnt area?',
    answers: [
      'Do not cool it — cover it and keep the person warm',
      'Cool it the same way, only for longer',
      'Put them in cold water',
    ],
    correct: 0,
    because:
        'Do not cool large areas — cover them and keep the person '
        'warm.',
  ),
  KnowledgeQuestion(
    id: 'cpr-no-breaths',
    guideId: 'cpr-adult',
    question: 'You cannot or will not give rescue breaths. What then?',
    answers: [
      'Keep pushing without interruption',
      'Wait for the ambulance',
      'Pause after every 30 compressions',
    ],
    correct: 0,
    because:
        'If you cannot or will not give breaths, keep pushing without '
        'stopping. Compression-only is markedly better than nothing.',
  ),
  KnowledgeQuestion(
    id: 'cpr-child-start',
    guideId: 'cpr-child',
    question: 'Resuscitating a child — what do you start with?',
    answers: [
      'Five rescue breaths',
      '30 compressions, as with an adult',
      'The defibrillator',
    ],
    correct: 0,
    because: 'Start with 5 rescue breaths, not with compressions.',
  ),
  KnowledgeQuestion(
    id: 'choking-infant',
    guideId: 'choking',
    question: 'An infant under one is choking. Abdominal thrusts?',
    answers: [
      'No — back blows, face down along the forearm',
      'Yes, but more gently',
      'Yes, the same as for an adult',
    ],
    correct: 0,
    because:
        'No abdominal thrusts on an infant under one year. Instead 5 '
        'back blows face-down along your forearm, then 5 chest '
        'thrusts face-up.',
  ),
  KnowledgeQuestion(
    id: 'shock-drink',
    guideId: 'shock',
    question: 'Somebody in shock asks for water. Do you give it?',
    answers: [
      'No, nothing to eat and nothing to drink',
      'Yes, small sips',
      'Only if they are fully awake',
    ],
    correct: 0,
    because:
        'Nothing to eat and nothing to drink, however firmly they '
        'ask. Surgery may be ahead.',
  ),
  KnowledgeQuestion(
    id: 'stroke-time',
    guideId: 'stroke',
    question: 'A suspected stroke. What must you remember?',
    answers: [
      'The time it started',
      'The blood pressure',
      'When they last ate',
    ],
    correct: 0,
    because: 'Note the time it started.',
  ),
  KnowledgeQuestion(
    id: 'unresponsive-gasping',
    guideId: 'unresponsive',
    question:
        'An unresponsive person takes occasional gasping breaths. Is that '
        'normal breathing?',
    answers: [
      'No — it is a sign of cardiac arrest',
      'Yes, as long as the chest moves',
      'Yes, but keep watching them',
    ],
    correct: 0,
    because:
        'Occasional gasps are not normal breathing. This agonal '
        'breathing is common in the first minutes of a cardiac arrest '
        'and is regularly mistaken for breathing — in doubt, treat it '
        'as no breathing.',
  ),
  KnowledgeQuestion(
    id: 'bleeding-tourniquet',
    guideId: 'severe-bleeding',
    question: 'A tourniquet is on. Loosen it now and then?',
    answers: [
      'No, it stays until medical staff take it off',
      'Yes, briefly every 20 minutes',
      'Yes, once the bleeding has stopped',
    ],
    correct: 0,
    because:
        'A tourniquet once applied stays on until medical staff '
        'remove it. Loosening and retightening is more dangerous than '
        'leaving it.',
  ),
  KnowledgeQuestion(
    id: 'anaphylaxis-after',
    guideId: 'anaphylaxis',
    question:
        'After the auto-injector things improve quickly. Does the person '
        'still need hospital?',
    answers: [
      'Yes, always',
      'No, not once the symptoms are gone',
      'Only if they still feel unwell',
    ],
    correct: 0,
    because:
        'Even if it improves quickly: always go to hospital. In a '
        'proportion of cases the reaction returns hours later.',
  ),
  KnowledgeQuestion(
    id: 'emergency-call-hangup',
    guideId: 'emergency-call',
    question: 'When do you hang up on an emergency call?',
    answers: [
      'When the control room says so',
      'When you have said everything',
      'As soon as the ambulance is on its way',
    ],
    correct: 0,
    because: 'Do not hang up until the dispatcher says so.',
  ),
  KnowledgeQuestion(
    id: 'aed-safe',
    guideId: 'aed',
    question: 'Can a defibrillator harm somebody who needs no shock?',
    answers: [
      'No, it analyses by itself and only then allows one',
      'Yes, which is why only trained people should use it',
      'Yes, if the pads are stuck on wrongly',
    ],
    correct: 0,
    because:
        'An AED never shocks somebody who does not need it. It '
        'analyses by itself and only then releases the button.',
  ),
  KnowledgeQuestion(
    id: 'recovery-turn',
    guideId: 'recovery-position',
    question: 'How long does somebody stay in the recovery position?',
    answers: [
      'At most 30 minutes, then turn them to the other side',
      'Until the ambulance arrives, without turning',
      'As long as it looks comfortable',
    ],
    correct: 0,
    because:
        'Turn them onto the other side after 30 minutes at the '
        'latest.',
  ),
  KnowledgeQuestion(
    id: 'suicide-asking',
    guideId: 'suicidal-ideation',
    question:
        'Somebody hints they do not want to live any more. Ask them '
        'directly?',
    answers: [
      'Yes, ask directly',
      'No, that is what puts the idea there',
      'Only hint at it and wait',
    ],
    correct: 0,
    because:
        'Talking about it does not make it more likely that somebody '
        'does it.',
  ),
  KnowledgeQuestion(
    id: 'panic-bag',
    guideId: 'anxiety-panic',
    question: 'Does a paper bag help during a panic attack?',
    answers: [
      'No, breathe with them instead',
      'Yes, it evens the breathing out again',
      'Only if somebody is hyperventilating',
    ],
    correct: 0,
    because:
        'No paper bag over the mouth. The 2025 guidelines endorse '
        'neither that nor similar home remedies; what they recommend is '
        'breathing with the person.',
  ),
  KnowledgeQuestion(
    id: 'drowning-breaths',
    guideId: 'drowning',
    question:
        'Somebody has been pulled from the water and is not breathing. '
        'Compressions only, or breaths as well?',
    answers: [
      'Breaths as well: 5 breaths first, then 30 to 2',
      'Compressions only, as for a cardiac arrest',
      'Press the water out first',
    ],
    correct: 0,
    because:
        'In drowning it is oxygen that runs out first. So here — unlike an '
        "adult's cardiac arrest — you start with the breaths.",
  ),
  KnowledgeQuestion(
    id: 'hypo-diet-drink',
    guideId: 'hypoglycaemia',
    question:
        'Low blood sugar, and there is a diet cola in the fridge. Will it '
        'do?',
    answers: [
      'No, there is no sugar in it',
      'Yes, cola is cola',
      'Yes, but only in a larger amount',
    ],
    correct: 0,
    because: 'No diet or light drinks. There is no sugar in them.',
  ),
  KnowledgeQuestion(
    id: 'frostbite-heater',
    guideId: 'frostbite',
    question: 'Hold frostbitten fingers up to a fan heater?',
    answers: [
      'No, warm them with body heat',
      'Yes, warm is warm',
      'Yes, but only briefly',
    ],
    correct: 0,
    because:
        'Not near direct heat such as a fan heater, a stove or a hot water '
        'bottle.',
  ),
  KnowledgeQuestion(
    id: 'nosebleed-head',
    guideId: 'nosebleed',
    question: 'Nosebleed. Tip the head back?',
    answers: [
      'No, slightly forward',
      'Yes, it stops sooner that way',
      'Does not matter, just pinch',
    ],
    correct: 0,
    because: 'Do not tip the head back. The blood then runs down the throat.',
  ),
  KnowledgeQuestion(
    id: 'snakebite-suck',
    guideId: 'snakebite',
    question: 'Adder bite. Tourniquet and suck the venom out?',
    answers: [
      'No, both do harm',
      'Tourniquet yes, sucking no',
      'Both, as fast as possible',
    ],
    correct: 0,
    because:
        'None of this helps and all of it can harm: a tourniquet, sucking '
        'the venom out, a cold compress, rubbing the bite, cutting it '
        'open.',
  ),
  KnowledgeQuestion(
    id: 'tick-oil',
    guideId: 'tick',
    question: 'Loosen a tick with oil or a match?',
    answers: [
      'No, just pull it out',
      'Yes, then it lets go by itself',
      'Oil only, never heat',
    ],
    correct: 0,
    because: 'No chemicals, no oil, no glue and no heat to stun or kill it.',
  ),
  KnowledgeQuestion(
    id: 'amputation-ice',
    guideId: 'amputation',
    question: 'A severed finger — straight onto ice?',
    answers: [
      'No, into a bag first, then into iced water',
      'Yes, the colder the better',
      'No, put it in water',
    ],
    correct: 0,
    because:
        'Not straight into water and not straight onto ice. That damages '
        'the tissue and can make reattachment impossible.',
  ),
  KnowledgeQuestion(
    id: 'jellyfish-water',
    guideId: 'jellyfish',
    question: 'Rinse a jellyfish weal with tap water?',
    answers: [
      'No, with seawater',
      'Yes, as long as it is clean',
      'Yes, and cool it afterwards',
    ],
    correct: 0,
    because: 'Do not rinse with fresh water — seawater.',
  ),
  KnowledgeQuestion(
    id: 'croup-air',
    guideId: 'croup',
    question: 'A croup attack in the night. What helps the child?',
    answers: [
      'Cool, fresh air at an open window',
      'Hot steam from the shower',
      'Lying down and going back to sleep',
    ],
    correct: 0,
    because:
        'No hot steam — no bowl of hot water, no hot shower. There is no '
        'evidence it helps, and it can scald.',
  ),
  KnowledgeQuestion(
    id: 'carbon-monoxide-first',
    guideId: 'carbon-monoxide',
    question: 'The carbon monoxide alarm goes off. What comes first?',
    answers: [
      'Out into the open, with everybody',
      'Open all the windows and wait inside',
      'Find out which appliance is to blame',
    ],
    correct: 0,
    because:
        'Get out into the open at once, with everybody who is there. Open '
        'windows and doors and switch the appliance off only if it is on '
        'your way and costs no time.',
  ),
];
