; ============ CONFIGURATION ============
; Shared settings live here (in git). What differs per PC — Lossless Scaling,
; the personal keys, Spotify/speaker paths — is in SETTINGS at the bottom,
; read from mediactrl_settings.ini.

global CONFIG := {
    ; matched against SourceAppUserModelId / process name
    SONG:    "spotify",

    ; native Spotify app — process name, used to activate (or launch) it
    ; when no SMTC session exists yet
    SONG_EXE: "Spotify.exe",

    ; bridge/bridge.js WebSocket port (127.0.0.1 only)
    BRIDGE_PORT: 9224,

    ; ── Video sites ─────────────────────────────────────────────────────────
    ; Sent to the Chrome extension on connect (config message), so this is the
    ; only place site settings live.
    ; match — domain (and its subdomains); fsButton — the site's own fullscreen
    ; button, clicked during the F19 nudge; playerSelector — the real player
    ; container (requestFullscreen fallback, and how hover previews are told
    ; apart from the real video); fsKey — last-resort key
    ; Douyin: no playerSelector — its feed mounts several players, so the
    ; active video is found by which one is actually playing. Its other button,
    ; .xgplayer-page-full-screen, is window-only "web fullscreen" that the
    ; browser doesn't report, so it isn't used.
    ; fsTarget — fullscreen this element directly instead of clicking
    ; fsButton. Douyin: #slidelist is its own feed fullscreen (what its h key
    ; does), which survives Lossless Scaling starting — the player button's
    ; fullscreen drops out — and, unlike h, asking twice can't toggle it off.
    ; commentPanel — the site's comment panel: while it's open, fullscreen
    ; counts as left for Lossless Scaling (off, back on when it closes).
    ; Douyin keeps it mounted at 0 width when closed.
    SITES: {
        youtube:  { match: "youtube.com",  fsButton: ".ytp-fullscreen-button", playerSelector: "#movie_player",         fsKey: "f" },
        bilibili: { match: "bilibili.com", fsButton: ".bpx-player-ctrl-full",  playerSelector: ".bpx-player-container", fsKey: "f" },
        douyin:   { match: "douyin.com",   fsButton: ".xgplayer-fullscreen",   playerSelector: "",                      fsKey: "h", fsTarget: "#slidelist", commentPanel: "#merge-all-comment-container" },
    },

    TICK_MS:            250,    ; video evaluation timer
    SEEK_SECONDS:       87,     ; e / q jump size
    SPEEDS:             [1.0, 1.5, 2.0, 3.0, 0.5],  ; keys 1 2 3 4 5
    HOLD_SPEED:         2.0,    ; d / Right held: play at this rate until released
    HOLD_TAP_MS:        300,    ; released sooner than this: a tap, sent as one Right
    CLICK_EXIT_WAIT_MS: 500,    ; b / video click: exit after the site's pause, at most this long
    LOSSLESS_ON_DELAY_MS: 50,   ; fullscreen must last this long before Lossless is turned on

    ; ── Page leveler (AGC) ───────────────────────────────────────────────────
    ; Runs in the page (Extension/content.js): each video's first 3 s of
    ; sound are measured and its gain moved toward targetDb, then locked for
    ; the rest of the video, so every video plays at about the same level —
    ; quiet ones up, loud ones down — without drifting while you watch. A
    ; lasting much louder part still turns it down, and a limiter catches
    ; peaks. Sent to the extension with the sites. It only attaches
    ; to sources Web Audio can hear; others play as they are.
    ;   sites      — the SITES it runs on; elsewhere video plays untouched
    ;   targetDb   — loudness every video is brought to (RMS dBFS; higher = louder)
    ;   maxBoostDb / maxCutDb — how far a video may be turned up / down
    ;   silenceDb  — quieter than this is a gap: the gain is held
    ;   limiterDb  — peaks above this are squashed
    ;   startDb    — where new videos start (-9 = about a third) until the
    ;                extension has learnt how loud the site's videos are on
    ;                average; then they start at that average's gain (F6
    ;                shows both), so most barely move. Learnt again after
    ;                the site's own volume slider moves
    PAGE_LEVELER: {
        enabled:    true,
        sites:      ["douyin"],
        targetDb:   -20,
        maxBoostDb: 18,
        maxCutDb:   18,
        silenceDb:  -50,
        limiterDb:  -3,
        startDb:    -9,
    },
    ; - / = in video mode on a leveler site move targetDb by this much, within
    ; these limits (elsewhere they're the site's own keys); the level you pick
    ; is remembered in mediactrl_settings.ini ([leveler])
    LEVEL_STEP_DB: 2,
    LEVEL_MIN_DB:  -40,
    LEVEL_MAX_DB:  -6,
}

; ── Per-PC settings ─────────────────────────────────────────────────────────
; mediactrl_settings.ini next to the script (gitignored), started from
; mediactrl_settings.example.ini on first run. These are the defaults for
; anything it doesn't set: a fresh PC gets the video features and the Spotify
; outro skip, nothing else.
global SETTINGS_FILE := A_ScriptDir . "\mediactrl_settings.ini"
SettingsFile.EnsureFile(SETTINGS_FILE, A_ScriptDir . "\mediactrl_settings.example.ini")
global SETTINGS := SettingsFile.Load(SETTINGS_FILE, {
    lossless: {enabled: false, hotkey: "{F1}"},
    keys:     {volume: false, brightness: false, spotify: false, shutdown: false},
    spotify:  {outroSkip: true, exePath: ""},
    speaker:  {harmanBass: false, peacePath: "", games: "",
               keepAwake: false, keepAwakeMinutes: 5, keepAwakeHz: 19000, keepAwakeDb: -20},
    leveler:  {targetDb: CONFIG.PAGE_LEVELER.targetDb},
})
; comma-separated process names (without .exe) → list
SETTINGS.speaker.gameList := []
for _game in StrSplit(SETTINGS.speaker.games, ",", " `t")
    if _game != ""
        SETTINGS.speaker.gameList.Push(_game)

global WASAPI_CLSIDS := {
    MMDeviceEnumerator: "{BCDE0395-E52F-467C-8E3D-C4579291692E}",
    IMMDeviceEnumerator: "{A95664D2-9614-4F35-A746-DE8DB63617E6}",
    IAudioSessionManager2: "{77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F}",
    IAudioSessionControl2: "{bfb7ff88-7239-4fc9-8fa2-07c950be9c6d}",
    IAudioMeterInformation: "{C02216F6-8C67-4B5B-9D00-D008E73E0064}",
    IAudioEndpointVolume: "{5CDF2C82-841E-4546-9722-0CF74078229A}",
    ISimpleAudioVolume: "{87CE5498-68D6-44E5-9215-6DA47EF883D8}"
}
