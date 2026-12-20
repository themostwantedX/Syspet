# AI Use Log

Record actual AI assistance used by the team. This project was reviewed and modified with AI assistance; the team must add dates, prompts, retained suggestions, changes, and its own verification. Do not claim that AI-generated code was independently tested unless you performed those tests.

| Date | Tool / question | What the team retained | What the team changed and verified |
|---|---|---|---|
| [actual date] | Assistance improving SysPet without Docker | [describe retained ideas] | [record actual Kali tests and changes] |

## 2026-12-17 — Animated mascot integration
- Asked AI to help replace the static ASCII mascot with a visual mascot that reacts to live system states.
- Kept: local image asset, CSS mood animations, mood-change transition, alert reaction, browser notification and optional sound hooks.
- Changed: mapped all seven project moods to distinct motion styles and status captions; kept telemetry and alert data sourced from the existing local API.
- Validation: Bash/Python self-tests and JavaScript syntax check; local API health and status endpoints checked. Visual browser testing and live stress tests on the target Kali VM remain to be performed by the team.
