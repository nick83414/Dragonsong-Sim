# Dragonsong-Sim

Dragonsong Sim is an FFXIV Sim made in the Godot engine. It's designed to be a solo/offline alternative to XIVsim for DSR Ultimate. Currently it has modules for P3 (Limit Cut), P5 (Wrath/Death of the Heavens), all of P6, and P7 exaflares. It supports standard PF strats for NA/EU (APD and LPDU), which can be changed in the options menu.

If you have any questions, feel free to ask on [Discord](https://discord.gg/P9adFHADrX).


## Instructions
To download the sim, head to the ⁠[releases](https://github.com/WCGH/Dragonsong-Sim/releases) page and download the latest zip file. Unzip and run dsr_sim.exe.

## Known Issues:
- Some movement animations and facing angle do not work properly on controller, or with mouse/keyboard if you have a controller plugged in.
- Some machines might experience slow loading or stutters on their first run.
- Limit Cut debuffs are missing durations.
- Having a dropdown menu open selected will prevent moving your camera with right click.
- There is no indicator of who received first Mortal Vow debuff when starting Phase 6 at a later stage.
- Tank Bots will not always make it to their safe spot in time in P6.

## 繁體中文機制與 TUUFLESS

依照中文版攻略練習時，請在主選單選「設定」→「預設攻略」→「TUUFLESS 中文版」。選「TUUFLESS」可使用 [Elemental 原版](https://github.com/Tuufless/FFXIV-Elemental-Raid-Macros/tree/main/_elemental/dsr)。兩版共用繁中讀條和失敗提示，技能譯名集中於 `scripts/mechanics_zh_tw.gd`。

| 機制 | TUUFLESS 中文版 | TUUFLESS |
| --- | --- | --- |
| P5 死刻（第 36–38 頁） | 預設由左至右為 MT、ST、H1、H2、D1、D2、D3、D4，可另存排序 | 沿用既有自訂排序 |
| P6 邪念之炎（第 47 頁） | 西至東為攻擊 1～4、鎖鏈 1 配禁止 1、鎖鏈 2 配禁止 2（依隊伍自訂） | 西散東分攤 |
| P6 第二次冰火線（第 57 頁） | 固定式，H1 北、H2 南、D2 和 D4 東北、D1 和 D3 西南，雙坦依龍嘴發光調整 | D3 南、其餘五人北 |

兩版皆採 P3 面東放塔、P5 死宣固定。P6 第一次冰火線由 H1／D1 站左、H2／D2 站右、D4／D3 站中。同色組由 D1、D2、D3 互換。傳毒順序為 DPS → MT → ST → D1（若 D1 起毒則改 D2）→ D3。

切換至或離開任一 TUUFLESS 預設會重設攻略相關的個別選項及邪念之炎標記方式。點名順序、箭頭方向、首次傳毒目標及各自的死刻排序會保留。場地標記沿用原設定。P7 目前僅支援百京核爆劍練習，未實作死亡輪迴劍的 3-3-2 踩塔或十億核爆劍。

執行 `godot --headless --script tests/tuufless_test.gd` 可檢查 20 種冰火線組合、邪念之炎優先順序、東西頭標順序及技能名稱顯示。

### Windows 本機補丁

在專案根目錄執行 `python tools/windows/build.py ../dist`。解壓縮產生的 `DSR-ZH-Windows.zip`，把 `Start-ZH.bat` 和`dsr-zh-v3.pck` 放在原版 `dsr-sim.exe`、`dsr-sim.pck` 旁邊，執行批次檔。繁中設定使用獨立的使用者資料夾。首次啟動時批次檔會複製原版執行檔為 `dsr-zh-v3.exe`，由 Godot 自動載入同名補丁封包。需要相容的 Godot 4.2 以上版本及素材路徑。

原版 v1.1 的素材結構已改變。請保留其 `dsr-sim.exe` 和 `dsr-sim.pck`，執行 `Get-Assets.bat` 並確認下載，或從[原作者 v1.0.7](https://github.com/WCGH/Dragonsong-Sim/releases/download/v1.0.7/dragonsong-sim-v1.0.7.zip) 只解壓縮 `dsr_sim.pck` 到同一資料夾。補丁會優先使用底線檔名的素材包。

### v1.1 專用 V4

使用原作者 Windows v1.1（dsr-sim.pck SHA-256 為 `adc47de1e02d6eff6d8b0cdb03662e416180ccf1561d9c4309898cba09c051ae`）時請改用 `python3 -B tools/v11/build.py ../dist-v4`。操作及位置見 [V4 說明](tools/v11/Readme-ZH.txt)。此版使用原版場景和血條，在本機建立獨立檔案，下載包只含修改工具與補丁。
