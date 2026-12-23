<p align="center"><img src="docs/icon.png" width="96" height="96" alt="CodexCloud"></p>
<h1 align="center">CodexCloud</h1>

[한국어](README.md) · English

Check whether Codex is still working and how much of your allowance is left from the Mac menu bar. If you see 75% next to the cloud, you have 75% left.

<p align="center"><img src="docs/Orbit.gif" width="720" alt="Motion preview showing a single moving outline in Standard mode and two moving segments with a lightning bolt in Fast mode"></p>

Click the cloud to see when each limit resets. These views use sample data.

<p align="center"><img src="docs/en-light.png" width="296" alt="Light menu with both five-hour and weekly limits"> <img src="docs/en-dark.png" width="296" alt="Dark menu with both five-hour and weekly limits"></p>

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

The app estimates activity from local session logs. Every two seconds, it checks for files modified in the last 15 minutes under `~/.codex/sessions`. It reads up to the last 4 MiB of each changed file to find task start, completion and cancellation events. CodexCloud doesn’t save or send chat content. If the app inherits `CODEX_HOME`, it uses that directory.

The indicator may be inaccurate if a session goes quiet for 15 minutes or the log format changes. If the app can’t find the CLI, check the [locations it searches](Sources/Limits.swift). If you see no balance, run `codex login status` in Terminal and choose Refresh.
