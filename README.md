<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/cover-dark.webp">
  <img alt="Token Burn in the macOS menu bar and its plan panel. Claude has 66% of the session and 78% of the week left. Codex reports only a weekly limit, with 82% left." src="docs/readme/cover-light.webp" width="100%">
</picture>
</p>

<p align="center">
  <strong>Token Burn shows your remaining Claude Code and Codex quota in the Mac menu bar.</strong><br>
  See which plan to use before it resets.
</p>

<p align="center">
  <a href="https://github.com/multi-turn-inc/ai-usage-meter/releases/latest"><strong>Download</strong></a> ·
  <a href="#install">Homebrew</a> ·
  <a href="#read-the-meter">Meters</a> ·
  <a href="#privacy">Privacy</a>
</p>

## Install

Token Burn requires **macOS 26 (Tahoe) or later**. Sign in to [Claude Code](https://code.claude.com/docs/en/overview) or [Codex CLI](https://github.com/openai/codex) on this Mac, then install with Homebrew:

```sh
brew install --cask multi-turn-inc/tap/token-burn
```

Or download the [latest DMG](https://github.com/multi-turn-inc/ai-usage-meter/releases/latest) and drag **Token Burn** into Applications. Open the app and click the meter. No separate API key is needed.

Both options install the latest release. The screenshots and meter guide below preview an [unreleased update](https://github.com/multi-turn-inc/ai-usage-meter/tree/fb68d64be0682030a57eb10bcf400237b36a161d). Hover percentages and striped meters aren't in v4.5.1.

## Read the meter

The bars show **what's left**, not what you've used. Hover for percentages, or click for reset times. The bars pulse while a tool is active.

<p align="center">
  <img src="docs/readme/meters.webp" width="100%" alt="Five menu bar states: both windows, 5h only, 7d only, limit reached (empty), and no current reading (diagonal stripes).">
</p>

- **5h + 7d:** The width of the colored bars shows the five-hour balance. Their height shows the weekly balance.
- **5h or 7d:** A label tells you which limit the provider reported. A solid, unsegmented bar shows only the weekly balance. Read its height, not its width.
- **Empty or striped:** An empty meter means the limit was reached. Stripes mean there's no current reading. A last-known balance in the panel won't drive a recommendation.

If Claude omits the five-hour limit, the panel hides it. If Claude reports **0% used**, the panel shows **100% left**. Model-specific caps and workspace credits have their own labels.

## Which plan should I use?

Suppose your team plan has **29% left and resets tonight**. Your personal plan has **78% left and resets in five days**. If both can run your next session, Token Burn suggests the team plan first. Its unused quota disappears sooner.

Click **Copy command**, then paste and run it in your terminal to start a new session on that plan. Your current session stays put. To keep watching a particular plan, right-click it in the panel and pin it to the menu bar.

<details>
<summary><strong>How Token Burn compares plans</strong></summary>

- Claude and Codex get separate recommendations. Two logins for the same plan share a row, but a personal account and a team seat stay separate.
- Among usable plans, the one whose long-term quota resets first usually wins. If no reset time is available, the plan with the most room wins. When reset times are less than an hour apart, Token Burn favors its previous pick.
- A blocked session puts the plan on hold. Plans below 5% are skipped when another has room. Workspace credit limits count, but a cap on one model doesn't rule out the entire plan.
- A ChatGPT login can list more workspaces than it can read. Connect each additional workspace from the panel to see its limits.

</details>

## Privacy

**Quota comes from the provider.** Token Burn uses your existing CLI sign-ins to request limits and account details from Anthropic and OpenAI. It can keep a copy of Claude credentials in your macOS Keychain. Only logins created by Token Burn are renewed by the app. Your CLI manages its own login.

**Token counts stay on your Mac.** The app reads local session logs in the background. It doesn't upload those logs to calculate usage. The daily token total and the provider's quota percentages measure different things.

<details>
<summary><strong>Local data and refresh settings</strong></summary>

- Claude Code: Keychain or `~/.claude/.credentials.json` for the default login, and `~/.claude/projects/` for token counts.
- Codex: `auth.json`, `sessions/` and `archived_sessions/` under `CODEX_HOME` (normally `~/.codex/`).
- History: when saving, Token Burn keeps the latest quota sample per login per minute for the last seven days in `~/Library/Application Support/AIUsageMeter/usage_history.json`.
- Settings: refresh every 1, 5, 15 or 30 minutes, launch at login, or choose from ten languages.

</details>

## Development

Use Xcode with the macOS 26 SDK or newer. In the repository root, run:

```sh
swift build
swift test
```

The regression scripts use sample data, not live account credentials:

```sh
./scripts/verify-menu-bar.sh
./scripts/verify-token-accounting.sh
```

The screenshots use [fictional accounts](Sources/AIUsageMeter/Dev/BlogRenderer.swift). The [plan advisor](Sources/AIUsageMeterCore/PlanAdvisor.swift) and log parsers live in [AIUsageMeterCore](Sources/AIUsageMeterCore).

[MIT license](LICENSE) · [Third-party notices](docs/THIRD_PARTY_NOTICES.md)
