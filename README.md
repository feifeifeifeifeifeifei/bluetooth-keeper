# BlueKeeper

A tiny macOS menu-bar app that stops your Bluetooth speaker from disconnecting
when you pause the music.

<p align="center">
  <img src="icon/preview-512.png" width="180" alt="BlueKeeper icon">
</p>

## Why

Lots of Bluetooth speakers drop into a power-saving standby after a few minutes of
silence and disconnect — and often there's no setting to turn that off. The only
reliable fix is to keep a continuous audio signal flowing so the speaker never
sees "no signal".

BlueKeeper keeps **one continuous, effectively inaudible stream** open to your
current Bluetooth output, so the speaker stays connected until you actually want
it gone.

## Features

- **One-click toggle** from the menu bar.
- **Bluetooth-aware:** keeps the speaker awake only while your current output is a
  Bluetooth device; switch to the built-in speakers and it stops on its own.
- **Two sound modes:**
  - **Ultra-low (default)** — a ~20 Hz sine at a very low level (default −70 dBFS).
    Effectively inaudible, but carries real energy so the speaker stays awake.
  - **Pure silent** — digital silence. 100% inaudible; may or may not keep every
    speaker awake (depends on the speaker).
- **Strength slider** (−80…−50 dBFS) — nudge it up if the lowest setting doesn't
  hold your speaker.
- **Preview button** — hear exactly how quiet the keep-alive signal is while tuning.
- **Launch at login.**
- **Quiet hours** — auto-pause during a window (e.g. 00:00–08:00).
- **Menu status** — shows the current output device and whether it's keeping awake.
- **Language:** English (default) / 中文, switchable at runtime.

## Screenshots

<p align="center">
  <img src="docs/1.png" width="288" alt="Menu popover keeping a Bluetooth speaker awake" valign="top">
  &nbsp;&nbsp;
  <img src="docs/2.png" width="360" alt="Settings window" valign="top">
</p>

<p align="center">
  <em>Left: the menu popover — status, current output device, and the main toggle.
  Right: settings — sound mode, strength, launch at login, quiet hours, language.</em>
</p>

## Requirements

- macOS 14+
- To build: Xcode / Swift 6 toolchain
- To regenerate the icon: `rsvg-convert` (`brew install librsvg`) — a prebuilt
  `icon/AppIcon.icns` is committed, so this is optional.

## Build & run

```bash
# run tests (pure logic: quiet-hours, signal, state machine, settings, i18n)
swift test

# quick run (unbundled; menu-bar icon appears, login-item disabled in this mode)
swift run

# build the real .app (release build, embeds icon, ad-hoc signed)
scripts/package_app.sh
open BlueKeeper.app

# install
cp -R BlueKeeper.app /Applications/
```

## Tuning it for your speaker

Bluetooth speakers differ in how they detect "no signal", so pick what holds
*your* speaker with the least sound:

1. Select your speaker as the Mac's output, start playing nothing.
2. Enable BlueKeeper. Leave it 15+ minutes and confirm it doesn't disconnect.
3. If it still disconnects on **Ultra-low / −70 dB**, raise the strength slider a
   notch and retry. If **Pure silent** already holds it, use that — it's fully silent.

Use **Preview** while dragging the slider to hear when the tone becomes audible,
and stay just below that.

## Notes

- Keeping the speaker awake keeps the Bluetooth radio + speaker powered, so on a
  laptop it costs a little battery. That's inherent to the approach.
- Login-at-login works most reliably when the app lives in `/Applications`.

---

## 中文说明

很多蓝牙音箱闲置几分钟就进省电待机、自动断开,而且往往没法关掉这个行为。唯一可靠的
办法是**持续送一路几乎听不见的音频信号**,让音箱一直觉得"有信号"。BlueKeeper 就是干这个的
菜单栏小工具:

- 菜单栏一键开关;仅当当前输出是蓝牙设备时才保活,切回内置扬声器自动停。
- 两种声音模式:**极低(默认,~20Hz、−70dB,几乎听不见)** / **纯静音**。
- 保活强度滑块、试听按钮、开机自启、深夜静默时段、菜单状态显示。
- 语言:默认英语,可切中文,运行时即时生效。

构建:`swift test` 跑测试,`scripts/package_app.sh` 打出 `BlueKeeper.app`。
调校:选你的音箱做输出 → 开启 → 放着 15 分钟不断即可;极低档 −70dB 若还断,把滑块往上拨一点;
纯静音若能稳住就用纯静音(完全无声)。
