CREATE TABLE competitions (
    id INTEGER NOT NULL,
    name TEXT NOT NULL,
    tier INTEGER,
    youtube_channel_url TEXT,
    parent_competition_id INTEGER REFERENCES competitions(id),
    PRIMARY KEY (id)
) STRICT;

CREATE TABLE seasons (
    id INTEGER NOT NULL,
    competition_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    year INTEGER,
    season_number INTEGER,
    lifecycle_status TEXT NOT NULL,
    lifecycle_status_source TEXT NOT NULL,
    group_draw_video_url TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (competition_id) REFERENCES competitions (id)
) STRICT;

CREATE TABLE events (
    id INTEGER NOT NULL,
    season_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    date_iso TEXT,
    event_type TEXT,
    matchday_number INTEGER,
    event_semantics_key TEXT,
    location TEXT,
    venue TEXT,
    is_rescheduled INTEGER,
    rescheduled_from_event_id INTEGER,
    status TEXT,
    live_video_url TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (season_id) REFERENCES seasons (id),
    FOREIGN KEY (rescheduled_from_event_id) REFERENCES events (id)
) STRICT;

CREATE TABLE event_route_locations (
    event_id INTEGER NOT NULL,
    location TEXT NOT NULL,
    venue TEXT,
    city TEXT NOT NULL,
    country_code TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    timezone TEXT NOT NULL,
    precision TEXT NOT NULL,
    source_url TEXT,
    PRIMARY KEY (event_id),
    FOREIGN KEY (event_id) REFERENCES events (id)
) STRICT;

CREATE TABLE event_participants (
    event_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    PRIMARY KEY (event_id, person_id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (event_id) REFERENCES events (id)
) STRICT;

CREATE TABLE event_roles (
    event_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    role TEXT NOT NULL,
    PRIMARY KEY (event_id, person_id, role),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (event_id) REFERENCES events (id)
) STRICT;

CREATE TABLE persons (
    id INTEGER NOT NULL,
    name TEXT NOT NULL,
    name_normalized TEXT,
    country TEXT,
    country_code TEXT,
    instagram_url TEXT,
    twitter_url TEXT,
    facebook_url TEXT,
    youtube_url TEXT,
    twitch_url TEXT,
    website_url TEXT,
    PRIMARY KEY (id)
) STRICT;

CREATE TABLE person_aliases (
    id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    alias TEXT NOT NULL,
    alias_normalized TEXT NOT NULL,
    alias_type TEXT NOT NULL,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id)
) STRICT;

CREATE TABLE person_facets (
    id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    facet_key TEXT NOT NULL,
    status_key TEXT,
    is_primary INTEGER NOT NULL,
    start_date TEXT,
    end_date TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id)
) STRICT;

CREATE TABLE person_competition_affiliations (
    id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    competition_id INTEGER NOT NULL,
    affiliation_key TEXT NOT NULL,
    is_current INTEGER NOT NULL,
    is_primary INTEGER NOT NULL,
    start_date TEXT,
    end_date TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (competition_id) REFERENCES competitions (id),
    FOREIGN KEY (person_id) REFERENCES persons (id)
) STRICT;

CREATE TABLE person_works (
    id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    work_type TEXT NOT NULL,
    title TEXT NOT NULL,
    subtitle TEXT,
    release_date TEXT,
    external_url TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id)
) STRICT;

CREATE TABLE person_content_sources (
    id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    platform TEXT NOT NULL,
    source_type TEXT NOT NULL,
    content_scope TEXT NOT NULL,
    ownership_type TEXT NOT NULL,
    title TEXT,
    handle TEXT,
    url TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id)
) STRICT;

CREATE TABLE teams (
    id INTEGER NOT NULL,
    name TEXT NOT NULL,
    location TEXT,
    instagram_url TEXT,
    PRIMARY KEY (id)
) STRICT;

CREATE TABLE team_members (
    team_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    PRIMARY KEY (team_id, person_id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (team_id) REFERENCES teams (id)
) STRICT;

CREATE TABLE season_teams (
    season_id INTEGER NOT NULL,
    team_id INTEGER NOT NULL,
    group_key TEXT NOT NULL,
    country_code TEXT NOT NULL,
    captain_person_id INTEGER NOT NULL,
    PRIMARY KEY (season_id, team_id),
    FOREIGN KEY (team_id, captain_person_id) REFERENCES team_members (team_id, person_id),
    FOREIGN KEY (team_id) REFERENCES teams (id),
    FOREIGN KEY (season_id) REFERENCES seasons (id)
) STRICT;

CREATE TABLE season_participants (
    season_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    role TEXT NOT NULL,
    group_key TEXT,
    status TEXT,
    retired_after_matchday INTEGER,
    replaces_person_id INTEGER,
    active_from_matchday INTEGER,
    PRIMARY KEY (season_id, person_id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (season_id) REFERENCES seasons (id),
    FOREIGN KEY (replaces_person_id) REFERENCES persons (id)
) STRICT;

CREATE TABLE battles (
    id INTEGER NOT NULL,
    event_id INTEGER NOT NULL,
    scheduled_event_id INTEGER,
    mc1_id INTEGER,
    mc2_id INTEGER,
    battle_format TEXT,
    event_block INTEGER,
    display_order INTEGER,
    winner_id INTEGER,
    winner_slot_id INTEGER,
    score TEXT,
    mc1_score INTEGER,
    mc2_score INTEGER,
    mc1_battle_points INTEGER,
    mc2_battle_points INTEGER,
    replica_count INTEGER,
    score_type TEXT,
    result_note_key TEXT,
    round_label TEXT,
    round_key TEXT,
    round_group TEXT,
    standings_override TEXT,
    standings_override_reason_key TEXT,
    beat_type TEXT,
    beat_is_wildcard INTEGER,
    video_id TEXT,
    video_offset_sec INTEGER,
    video_url TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (winner_id) REFERENCES persons (id),
    FOREIGN KEY (mc2_id) REFERENCES persons (id),
    FOREIGN KEY (mc1_id) REFERENCES persons (id),
    FOREIGN KEY (event_id) REFERENCES events (id),
    FOREIGN KEY (scheduled_event_id) REFERENCES events (id),
    FOREIGN KEY (winner_slot_id) REFERENCES battle_slots (id),
    CHECK (video_offset_sec IS NULL OR video_offset_sec >= 0)
) STRICT;

CREATE TABLE battle_slots (
    id INTEGER NOT NULL,
    battle_id INTEGER NOT NULL,
    slot INTEGER NOT NULL,
    name TEXT,
    score INTEGER,
    team_id INTEGER,
    PRIMARY KEY (id),
    FOREIGN KEY (battle_id) REFERENCES battles (id),
    FOREIGN KEY (team_id) REFERENCES teams (id),
    UNIQUE (battle_id, slot)
) STRICT;

CREATE TABLE battle_slot_members (
    id INTEGER NOT NULL,
    battle_slot_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    position INTEGER,
    role TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (battle_slot_id) REFERENCES battle_slots (id)
) STRICT;

CREATE TABLE battle_judges (
    battle_id INTEGER NOT NULL,
    judge_id INTEGER NOT NULL,
    vote TEXT,
    mc1_points INTEGER,
    mc2_points INTEGER,
    published_mc1_points INTEGER,
    published_mc2_points INTEGER,
    score_status TEXT,
    source_url TEXT,
    score_note TEXT,
    PRIMARY KEY (battle_id, judge_id),
    FOREIGN KEY (judge_id) REFERENCES persons (id),
    FOREIGN KEY (battle_id) REFERENCES battles (id)
) STRICT;

CREATE TABLE brackets (
    id INTEGER NOT NULL,
    event_id INTEGER NOT NULL,
    format TEXT,
    has_third_place INTEGER,
    PRIMARY KEY (id),
    FOREIGN KEY (event_id) REFERENCES events (id)
) STRICT;

CREATE TABLE bracket_matches (
    id INTEGER NOT NULL,
    bracket_id INTEGER NOT NULL,
    round_key TEXT NOT NULL,
    round_index INTEGER NOT NULL,
    match_index INTEGER NOT NULL,
    side TEXT,
    next_match_id INTEGER,
    seed1_person_id INTEGER,
    seed2_person_id INTEGER,
    battle_id INTEGER,
    PRIMARY KEY (id),
    FOREIGN KEY (battle_id) REFERENCES battles (id),
    FOREIGN KEY (seed2_person_id) REFERENCES persons (id),
    FOREIGN KEY (seed1_person_id) REFERENCES persons (id),
    FOREIGN KEY (next_match_id) REFERENCES bracket_matches (id),
    FOREIGN KEY (bracket_id) REFERENCES brackets (id)
) STRICT;

CREATE TABLE bracket_match_seeds (
    id INTEGER NOT NULL,
    bracket_match_id INTEGER NOT NULL,
    slot INTEGER NOT NULL,
    person_id INTEGER,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (bracket_match_id) REFERENCES bracket_matches (id)
) STRICT;

CREATE TABLE season_standings (
    id INTEGER NOT NULL,
    season_id INTEGER NOT NULL,
    name TEXT,
    group_key TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (season_id) REFERENCES seasons (id)
) STRICT;

CREATE TABLE season_standings_entries (
    id INTEGER NOT NULL,
    season_standings_id INTEGER NOT NULL,
    position INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    points INTEGER,
    points_per_battle REAL,
    battles_fought INTEGER,
    wins INTEGER,
    wins_after_replica INTEGER,
    losses INTEGER,
    losses_after_replica INTEGER,
    mvp_rounds INTEGER,
    inherited_points INTEGER,
    retirement_bonus_points INTEGER,
    PRIMARY KEY (id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (season_standings_id) REFERENCES season_standings (id)
) STRICT;

CREATE TABLE season_team_standings (
    season_id INTEGER NOT NULL,
    team_id INTEGER NOT NULL,
    display_order INTEGER NOT NULL,
    rank INTEGER,
    points INTEGER NOT NULL,
    wins INTEGER NOT NULL,
    replica_wins INTEGER NOT NULL,
    replica_losses INTEGER NOT NULL,
    losses INTEGER NOT NULL,
    battle_points INTEGER NOT NULL,
    mvp_count INTEGER NOT NULL,
    source_url TEXT,
    PRIMARY KEY (season_id, team_id),
    FOREIGN KEY (season_id, team_id) REFERENCES season_teams (season_id, team_id)
) STRICT;

CREATE TABLE season_champions (
    id INTEGER NOT NULL,
    season_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    method TEXT NOT NULL,
    source_event_id INTEGER,
    source_battle_id INTEGER,
    champion_ig_url TEXT,
    PRIMARY KEY (id),
    FOREIGN KEY (source_battle_id) REFERENCES battles (id),
    FOREIGN KEY (source_event_id) REFERENCES events (id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (season_id) REFERENCES seasons (id)
) STRICT;

CREATE TABLE season_champion_photos (
    season_champion_id INTEGER NOT NULL,
    display_order INTEGER NOT NULL,
    instagram_url TEXT,
    photo_ref_id INTEGER NOT NULL,
    PRIMARY KEY (photo_ref_id),
    FOREIGN KEY (season_champion_id) REFERENCES season_champions (id)
) STRICT;

CREATE TABLE season_lineup_champions (
    season_id INTEGER NOT NULL,
    battle_slot_id INTEGER NOT NULL,
    instagram_url TEXT,
    PRIMARY KEY (season_id),
    FOREIGN KEY (battle_slot_id) REFERENCES battle_slots (id),
    FOREIGN KEY (season_id) REFERENCES seasons (id)
) STRICT;

CREATE TABLE event_winners (
    event_id INTEGER NOT NULL,
    person_id INTEGER NOT NULL,
    photo_source_url TEXT,
    PRIMARY KEY (event_id),
    FOREIGN KEY (person_id) REFERENCES persons (id),
    FOREIGN KEY (event_id) REFERENCES events (id)
) STRICT;

CREATE TABLE official_instagram_profiles (
    competition_id INTEGER NOT NULL REFERENCES competitions (id),
    handle TEXT NOT NULL COLLATE NOCASE,
    profile_url TEXT NOT NULL,
    PRIMARY KEY (competition_id, handle),
    CHECK (length(handle) BETWEEN 1 AND 30 AND handle NOT GLOB '*[^A-Za-z0-9._]*'),
    CHECK (profile_url = 'https://www.instagram.com/' || handle || '/')
) STRICT;
CREATE TABLE battle_audience_votes (
    battle_id INTEGER NOT NULL REFERENCES battles(id),
    ballot_no INTEGER NOT NULL CHECK (ballot_no >= 1),
    vote TEXT NOT NULL CHECK (vote IN ('mc1', 'mc2', 'replica')),
    percentage REAL CHECK (percentage BETWEEN 0 AND 100),
    source_url TEXT NOT NULL CHECK (length(trim(source_url)) > 0),
    video_offset_sec INTEGER CHECK (video_offset_sec >= 0),
    PRIMARY KEY (battle_id, ballot_no)
) STRICT;

CREATE UNIQUE INDEX voting_slot_owner ON battle_slots(battle_id,id);

CREATE TABLE battle_voting_sessions (
    id INTEGER PRIMARY KEY,
    battle_id INTEGER NOT NULL REFERENCES battles(id),
    sequence INTEGER CHECK(sequence > 0),
    phase TEXT NOT NULL CHECK(phase IN ('unknown','regulation','format_round','replica')),
    is_terminal INTEGER CHECK(is_terminal IN (0,1)),
    effect TEXT NOT NULL CHECK(effect IN ('unknown','round','aggregate','elimination','decisive','tiebreak')),
    unit TEXT CHECK(unit IN ('votes','points','percentage','rounds')),
    source_url TEXT,
    video_offset_ms INTEGER CHECK(video_offset_ms IS NULL OR (video_offset_ms >= 0 AND source_url IS NOT NULL)),
    UNIQUE(battle_id,sequence),
    UNIQUE(battle_id,id),
    CHECK(id > 0 OR (id = -battle_id AND is_terminal IS 1))
) STRICT;

CREATE UNIQUE INDEX one_terminal_vote ON battle_voting_sessions(battle_id) WHERE is_terminal=1;
CREATE UNIQUE INDEX one_decisive_vote ON battle_voting_sessions(battle_id) WHERE effect='decisive';

CREATE TABLE battle_voting_results (
    session_id INTEGER NOT NULL,
    slot_id INTEGER NOT NULL,
    battle_id INTEGER NOT NULL,
    value REAL CHECK(value >= 0),
    PRIMARY KEY(session_id,slot_id),
    FOREIGN KEY(battle_id,session_id) REFERENCES battle_voting_sessions(battle_id,id),
    FOREIGN KEY(battle_id,slot_id) REFERENCES battle_slots(battle_id,id)
) STRICT;

CREATE TABLE battle_judge_votes (
    session_id INTEGER NOT NULL REFERENCES battle_voting_sessions(id),
    judge_id INTEGER NOT NULL REFERENCES persons(id),
    kind TEXT NOT NULL CHECK(kind IN ('side','replica','abstain','unknown')),
    slot_id INTEGER,
    method TEXT NOT NULL CHECK(method IN ('legacy','observed','published','derived')),
    source_url TEXT,
    PRIMARY KEY(session_id,judge_id),
    CHECK((kind='side')=(slot_id IS NOT NULL)),
    FOREIGN KEY(session_id,slot_id) REFERENCES battle_voting_results(session_id,slot_id)
) STRICT;
