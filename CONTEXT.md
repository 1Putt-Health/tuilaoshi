# CONTEXT: TuiLaoShi's words

The words this repo uses, as the code defines them. Use these names in code, issues, PRs and
plans, and use one sense per word. Where a word has two senses, both are listed; say which you
mean. Paths point to where each word is defined.

## Learning

- **HSK**: China's proficiency levels. Pages are tagged `HSK1`–`HSK6` or `advanced`
  (`model.Page.Level`); the level orders new words, and an unlevelled page counts as 7
  (internal/wiki/gentle.go). HSK 3.0 (levels 1-6 and a
  7-9 band) is in internal/hsk: a word's level, and `hsk.Check` / `cmd/hsklevel` for the
  words of a text above a level.
- **Wiki page**: a markdown page of type grammar, vocabulary, character, reading, session or
  reference (internal/model/page.go). Pages are content only; review state never goes in their
  frontmatter.
- **Card**: one flashcard made from a page (character, vocabulary or grammar), with its SRS
  fields (internal/model/card.go). **Card id**: the page's path under wiki/, or `path#word` for
  a row of a vocabulary page.
- **Drill mode**: how a card is asked: recognition, production, sentence or listening.
- **Rating**: Again, Hard, Good or Easy (`DrillDifficulty`). Enter rates Good after a right
  answer and Again after a wrong one.
- **Review**: rating a card and rescheduling it (`Store.RecordReview`, internal/wiki/schedule.go).
- **Interval**: days to the next review. **Scheduler**: classic (SM-2-style) or FSRS
  (internal/wiki/srs.go, fsrs.go).
- **Due**: next review on or before today, in calendar days (`Card.IsDue`, `DueItems`).
- **Lapse**: a miss, counted per card. Six lapses make a **hard word** (internal/wiki/history.go).
- **New words a day**: how many unseen cards join the reviews daily (default 10).
  **Gentle start**: only scheduled cards plus today's new words are studied; the rest wait in
  order (internal/wiki/gentle.go). **Study ahead** adds ten more today.
- **Learned / mastered**: a character at a 2-day / 7-day interval. Mastered counts open stages.
- **Level** (the learner's): from level points earned by learned and mastered characters
  (internal/journey/level.go). Not the HSK level.
- **Level check**: the adaptive diagnostic that climbs HSK levels per skill (internal/assess).
  **Mock test**: a generated exam paper (internal/assess/mock.go).
- **Token**: a piece of reading text, a known word or other text (internal/segment).
  **Glosser**: the one place that turns a line into tokens with pinyin and meaning
  (`Core.glosser`, mobile/reading.go).
- **Pinyin**: diacritics in display, tone numbers in file names (`ni3-hao3`); 一 and 不 in
  citation tones (yī, bù), never yí/yì/bú (contentcheck enforces it).
- **progress.db**: the learner's progress, one SQLite file ignored by git
  (internal/wiki/progress.go): `schedules`, `reviews`, and old YAML docs in `docs`.
- **Session**: one recorded practice run: drill, chat, review or battle (internal/model/session.go).
- **Bounty**: one of three daily tasks counting only fresh recall. **Streak**: days studied in a
  row; a **streak shield** (all three bounties) covers one missed day.

## Journey to the West

- **The pilgrims** (companions.yaml), each joining as stages are cleared, each with an effect in
  battle:
  - **唐僧 Tang Sanzang**, the master: guides the journey.
  - **孙悟空 Sun Wukong**, the Monkey King: fights difficult characters (`reveal`).
  - **猪八戒 Zhu Bajie**, Pigsy: helps with radicals (`half_combo`). His rake has nine teeth.
  - **沙悟净 Sha Wujing**, Sandy: organizes reviews (`shield`). His staff is straight.
  - **白龙马 the White Dragon Horse**: speeds up learning (`first_strike`).
- **Tribulation** (难): one of the novel's 81 tribulations (tribulations.yaml).
- **Stage**: a tribulation as a step of the game: locked, open or cleared. It opens with enough
  mastered characters, and clearing its battle clears it (internal/journey/stages.go).
- **Region**: a stretch of the road, walked as one tile map (regions.yaml, 24).
- **Bestiary entry**: a demon from the novel. **Boss**: a demon king fought at a stage.
- **White Bone Demon** (三打白骨精, "Baigu"): comes three times in disguise (village girl, old
  woman, old man), each seen through by a skill: reading, listening, writing. Not a battle of
  questions (internal/journey/baigu.go, internal/fight/baigu.go).
- **Guanyin's letter** (观音来信): Monday's letter about the week, from the review log.

## The game

- **Camp**: the hub every screen is reached from (Mac dashboard, iPhone CampView).
- **Road**: walking a region's tile map, shared by Mac and phone (internal/road).
  **Trail**: the party's Oregon-Trail-style state: days, pace, rations, water, health and
  morale (internal/journey/trail.go). **Morale**: a member's spirits, 0–100.
- **Crossing**: an obstacle on the road with choices. **Grammar gate**: the grammar pattern
  guarding a region's lair, passed by arranging tiles. **Event**: something that befalls the
  party on the trail. **Plot**: demons overheard plotting an ambush.
- **Town** (towns.yaml, 14): inn, store, temple, notice board, alms (化缘), riddles (字谜),
  gate (passport stamps), stone (a 成语 secret), haggle (讨价还价), errands (任务对话) and
  **Fiery Eyes** (火眼金睛), the mystery: three villagers, one a demon whose lie gives it away.
  **Town request**: a notice or letter to answer or write to.
- **Shrine** (土地庙): buys and crafts gear; gear changes battles, never schedules.
- **Battle**: answering questions to bring a foe's HP down (internal/rpg, internal/fight).
  **Foe**: whoever is fought (a JSON field, not a type). **Soldier**: a minion, elite or captain
  met before a stage's demon. **Spirit**: a hidden foe tied to a radical family.
  **Phases**: a boss falls to words, then to a grammar tile sentence. **Combo**: answers right in
  a row. **Encounter**: a demon met during a drill or on wild ground.
- **Inner Demon** (心魔): the weekly boss made from words missed since Monday.
  **Nightmare** (梦魇): a rematch with a beaten boss, asking only the weakest words.
- **Bonds**: social links with the four disciples. **Talk**: a graded conversation that raises a
  bond. **Idiom duel** (成语接龙), called **spar** on the phone: an idiom chain refereed by
  Claude.
- **Forge** (字炉): build a character from its components. **Material**: a drop crafted into
  gear. **Collection** (图鉴): cards for beaten foes and mastered characters, in sets.
- **Wallet**: copper cash (铜钱) and silver ingots (元宝).
- **Diary** (日记): a daily entry in Chinese, graded 0–2. **Gazette** (邸报): the weekly court
  news. **Spider's web** (盘丝洞): studied words linked by a shared character.
- **Theatre** (剧场): reading and listening to dialogue scenes on the Mac.

Words with more than one sense:

- **Rank**: the player's cultivation rank (journey.go); a soldier's rank; a bond's rank.
- **Chapter**: what a tribulation teaches (chapters.yaml) and the chapter being played as the
  pilgrims' scribe (mobile/chapter.go); a novel chapter retold by the storyteller; the
  **playable chapter**, the 3D web chapter the iPhone app carries (ios/App/PlayableChapter.swift).
- **Episode**: the learner's own subtitles and audio (internal/episode, kept in wiki/private);
  any dialogue read word by word (`model.Episode`).

## Claude

- **Grader**: grades Chinese 0–2 against criteria, with feedback (`claude.Client.GradeWriting`).
- **Server**: `/api/claude`. Signed-in devices reach Claude through it with a session token;
  the app never holds a key (internal/claude/server.go, apps/web/app/api/claude).
- **Cap**: the daily limit on Claude calls (the learner's `claude_cap`; `CLAUDE_DAILY_CAP` on the
  server). **Invited-only**: Claude and course content are for allow-listed accounts.
  **Offline**: answers checked locally against the card (`LocalGrade`).
- **Reply**: a Claude answer delivered to the screen that asked, even after it was left
  (`ui.Reply`, `ReplyTo`).

## The code

- **Core**: the Go engine as Swift sees it through gomobile; calls return JSON strings (mobile/).
- **Store**: reads and writes wiki pages, overlaid with saved schedules (`wiki.Store`).
- **Content**: the story data in internal/journey/content/*.yaml, checked by content_test.go.
- **Golden test**: a rendered Mac screen compared with testdata/*.golden (`UPDATE_GOLDEN=1`).
- **Bible**: cmd/artgen/bible.yaml, the blocks every art prompt is built from. **Shot**: a
  portrait's key-art brief.
- **Asset catalogue**: the shrunk paintings in ios/App/Assets.xcassets (scripts/ios-art.sh);
  originals stay outside git.
- **Living painting**: a still that breathes in SpriteKit. **Multiplane**: a `-plate` (the
  place, figure painted out) drifting behind a `-figure` (the cut-out) (ios/App/LivingPainting.swift).
