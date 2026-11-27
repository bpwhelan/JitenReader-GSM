# GSM Integration Notes

`JitenReader-GSM` is the source of truth for the Jiten Reader extension bundled
with GameSentenceMiner. Do not patch generated files under
`GameSentenceMiner/GSM_Overlay/jiten.reader` by hand; rebuild and sync from this
fork instead.

## GSM-specific extension changes

- The floating page parse button is disabled for GSM:
  - `src/shared/configuration/default-configuration.ts` defaults
    `showParseButton` to `false`.
  - `src/apps/parser/trigger.parser.ts` never appends `#ajb-parse-button`.
  - `src/views/settings.html` omits the `showParseButton` checkbox.
- `src/gsm/gsm-settings-bridge.js` is bundled as `js/gsm-settings-bridge.js`
  and loaded beside `js/ajb.js`. It answers
  `gsm-jiten-settings-request` messages with the active Jiten profile settings
  GSM needs, plus `hasApiKey` and `parsingPaused` availability flags.
- Chromium builds get the fixed manifest key
  `RDnU8X9qESWlTcGD55Vsdlfna93HJo1g` so Electron sees a stable extension ID.
  Firefox manifest transformation removes this Chrome-only key.

## Rebuild and sync

Run this from the fork root:

```powershell
.\local-build-chrome-overlay.ps1
```

The script runs a Chromium build, deletes the old
`GameSentenceMiner/GSM_Overlay/jiten.reader` contents, copies in the fresh
`jiten.reader/` build, and re-applies the GSM manifest display name/key checks.
