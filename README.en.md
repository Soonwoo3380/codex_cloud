<p align="center"><img src="docs/icon.png" width="96" height="96" alt="CodexCloud"></p>
<h1 align="center">CodexCloud</h1>

[한국어](README.md) · English

Check whether Codex is still working and how much of your allowance is left from the Mac menu bar. If you see 75% next to the cloud, you have 75% left.

<p align="center"><img src="docs/Orbit.gif" width="720" alt="Remaining usage rolls from 75% to 74% while Codex works in Standard and Fast modes"></p>

Click the cloud to see the model, reasoning effort, remaining allowance and reset time for each limit. The menus below use sample data.

<p align="center"><img src="docs/en-light.png" width="296" alt="Light menu with both five-hour and weekly limits"> <img src="docs/en-dark.png" width="296" alt="Dark menu with both five-hour and weekly limits"></p>

### When usage is running low

At 15% or less, the icon and bar for that limit turn orange. The first example shows 14% remaining in the five-hour window. At 0%, the bar is empty and the reset time stays visible.

<p align="center"><img src="docs/en-low.png" width="296" alt="14% left in the five-hour window"> <img src="docs/en-empty.png" width="296" alt="Empty five-hour allowance and the next reset time"></p>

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

- If your account has both five-hour and weekly limits, the menu bar shows the five-hour allowance. If you only have a weekly limit, it shows that instead. When no percentage is available, the app can show the credit balance supplied by Codex.
- The app checks your balance every five minutes. Click the cloud and choose **Refresh** to check sooner. If the request fails, the menu keeps the last known value and its timestamp.
- The `>_` symbol means Standard. A lightning bolt means Fast. Every five seconds, the app checks the top-level `service_tier` in your Codex configuration. Per-chat overrides won’t appear here.
- The outline stops moving when work ends. With Reduce Motion enabled, a dashed outline means working and a solid outline means idle.
- Choose **Quit CodexCloud** from the cloud menu to exit.

<details>
<summary>Preview the change from 75% to 74%</summary>

Only the digit that changes rolls up. In Fast mode, the lightning bolt pulses too. These GIFs are enlarged motion mockups.

<p align="center"><img src="docs/Roll.gif" width="546" alt="Standard mode digit transition"></p>
<p align="center"><img src="docs/Bolt.gif" width="680" alt="Fast mode digit transition"></p>
</details>

## Version and compatibility

| | v0.1.0 |
| --- | --- |
| System | macOS 14 Sonoma or later |
| Processor | Builds for the current Mac by default. Use `bash build.command --universal` for both Apple Silicon and Intel. |
| Languages | Korean and English, selected by macOS |
| Tested on | Apple Silicon, macOS 26.7.3, Codex CLI 0.160.1 |
| Requirements | Codex CLI signed in with ChatGPT and an internet connection |

We haven’t tested the app on an Intel Mac or macOS 14. To change the app language, go to System Settings > General > Language & Region > Applications, choose a language for CodexCloud and reopen it.

## Connection and privacy

CodexCloud is an unofficial app. It requests limits from the local Codex CLI through [app-server](https://developers.openai.com/codex/app-server/). You don’t need to enter an API key in CodexCloud.

Every two seconds, the app checks for changes in `~/.codex/sessions`. It reads the session type, task events, model name and reasoning effort. If several chats are active, the menu shows the most recently started user turn. When idle, it shows the last model and reasoning effort. Automatic reviews and subagents are excluded. A dash indicates a missing value.

Only sessions updated in the last 15 minutes count as active. The app also checks older records to find the last model. It reads the session header and up to the last 4 MiB of a file. CodexCloud doesn’t save or send chat content. If the app inherits `CODEX_HOME`, it uses that directory.

The indicator may be inaccurate if a session goes quiet for 15 minutes or the log format changes. If the app can’t find the CLI, check the [locations it searches](Sources/Limits.swift). If you see no balance, run `codex login status` in Terminal and choose Refresh.
