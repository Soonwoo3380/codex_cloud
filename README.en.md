<p align="center"><img src="docs/icon.png" width="96" height="96" alt="CodexCloud"></p>
<h1 align="center">CodexCloud</h1>

[한국어](README.md) · English

Check your remaining Codex allowance and task status in the Mac menu bar.

<p align="center"><img src="docs/usage-roll.gif?v=5" width="720" alt="Remaining allowance changes from 75% to 74% while Codex works in Standard and Fast modes"></p>

Click the cloud to see the model, reasoning effort, remaining allowance and reset time for each limit.

<p align="center"><img src="docs/en-light.png" width="296" alt="Light menu with both five-hour and weekly limits"> <img src="docs/en-dark.png" width="296" alt="Dark menu with both five-hour and weekly limits"></p>

### When usage is running low

When the menu bar shows 15% or less, the cloud and the symbol inside it turn orange.

<p align="center"><img src="docs/usage-low.gif?v=5" width="720" alt="Standard and Fast icons turn orange as the balance drops from 16% to 15%. The percentage stays white."></p>

<p align="center"><img src="docs/en-low.png" width="296" alt="14% left in the five-hour window"> <img src="docs/en-empty.png" width="296" alt="Empty five-hour allowance and the next reset time"></p>

### When your allowance returns to 100%

The cloud reappears after the digits spin and stop in random order.

<p align="center"><img src="docs/usage-refill.gif" width="480" alt="Three-second animation showing the remaining allowance return from 12% to 100%"></p>

## Install from source

This repository distributes source code only. You need macOS 14 or later and Xcode or the Command Line Tools. If you don't have either, run `xcode-select --install` in Terminal and finish the installation first.

Sign in to the [Codex CLI](https://developers.openai.com/codex/cli/) with ChatGPT. If you're new to Codex, install the CLI and run `codex login` in Terminal.

Quit any running copy of CodexCloud, then run these commands in Terminal.

```sh
git clone https://github.com/Soonwoo3380/codex_cloud.git
cd codex_cloud
bash scripts/test.sh
bash build.command
open CodexCloud.app
```

Look for the cloud in the menu bar. To keep the app in Applications, choose **Quit CodexCloud** from the cloud menu, move `CodexCloud.app` out of the `codex_cloud` folder into Applications, then reopen it.

## Using the app

- The limit shown in the menu bar depends on your plan.
- The app checks your balance every five minutes. Click the cloud and choose **Refresh** to check sooner. If the request fails, the menu keeps the last known value and its timestamp.
- The `>_` symbol means Standard. A lightning bolt means Fast. Every five seconds, the app checks the top-level `service_tier` in your Codex configuration. Per-chat overrides won’t appear here.
- The outline stops moving when work ends. With Reduce Motion enabled, a dashed outline means working and a solid outline means idle.
- Choose **Quit CodexCloud** from the cloud menu to exit.

<details>
<summary>Digit animations</summary>

<p align="center"><img src="docs/Roll.gif?v=5" width="546" alt="Standard mode digit transition"></p>
<p align="center"><img src="docs/Bolt.gif?v=3" width="680" alt="Fast mode digit transition"></p>
</details>

## Version and compatibility

| | v0.1.0 |
| --- | --- |
| System | macOS 14 Sonoma or later |
| Processor | Builds for the current Mac by default. Use `bash build.command --universal` for both Apple Silicon and Intel. |
| Languages | Korean and English, selected by macOS |
| Tested on | Apple Silicon, macOS 26.7.3, Codex CLI 0.160.1 |
| Requirements | Codex CLI signed in with ChatGPT and an internet connection |

## Connection and privacy

CodexCloud is an unofficial app. It requests limits from the local Codex CLI through [app-server](https://developers.openai.com/codex/app-server/). You don’t need to enter an API key in CodexCloud.

Every two seconds, the app checks for changes in `~/.codex/sessions`. It reads the session type, task events, model name and reasoning effort. If several chats are active, the menu shows the most recently started user turn. When idle, it shows the last model and reasoning effort. Automatic reviews and subagents are excluded. A dash indicates a missing value.

Only sessions updated in the last 15 minutes count as active. The app also checks older records to find the last model. It reads the session header and up to the last 4 MiB of a file. CodexCloud doesn’t save or send chat content. If the app inherits `CODEX_HOME`, it uses that directory.

The indicator may be inaccurate if a session goes quiet for 15 minutes or the log format changes. If the app can’t find the CLI, check the [locations it searches](Sources/Limits.swift). If you see no balance, run `codex login status` in Terminal and choose Refresh.

## License

You may install and modify CodexCloud for personal, noncommercial use and learning. Commercial use, sale, resale and redistribution require separate permission. [Full license](LICENSE)
