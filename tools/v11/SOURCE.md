# 繁中版原始碼與發佈

本分支 zh-tw-source 保存繁中版專案、測試及建置工具。Windows 版使用 tools/v11/build.py 建置安裝包，啟動時再結合原作者 v1.1 的素材。原版 ZIP、PCK 與執行檔需另外取得。P2 地圖來源見 Readme-ZH.txt。

在儲存庫根目錄使用 Python 3 建置更新包。

```sh
python3 -B tools/v11/build.py /tmp/dsr-update
```

完整建置需 Linux、Bash、Python 3、Go、Godot 4.7.2，以及原作者發布的 dsr-sim-1.1.0.zip。使用全新的輸出目錄，將下方路徑替換為實際 ZIP 路徑。

```sh
out=$(mktemp -d)
DSR_ARCHIVE=/path/to/dsr-sim-1.1.0.zip bash tools/v11/portable/release.sh "$out"
```

每次發佈請同步提交本分支的程式、測試、版本資訊和啟動器雜湊清單，再將驗證完成的 DSR-ZH-Windows.zip、Play-DSR-TUUFLESS.exe 和 latest.json 發佈到 zh-tw-download。保留 main 原有內容。

## V8.14 P2 校正依據

- [三份公開 FFLogs 匯出](https://github.com/JRSoftwareSolutions/xivlogsanalyser/tree/003cd585ae9680ec3e15eb77b09ec0d210e849fc/data) 使用 calculateddamage 29564 和 25577，合併同一波的多目標事件。50 場首波和 155 個相鄰間隔的中位數均為 1426 ms，19 場完整七波的總時間中位數為 9983 ms。落地時間不直接證明鎖定時間，沿用第一輪塔結算時取樣。
- [BossMod 跑速參考](https://github.com/awgil/ffxiv_bossmod/blob/83cc0b9ee879bab77a9fa3bc37d87de633feeea9/BossMod/AI/AIRotationModule.cs) 與 [P2 半徑](https://github.com/awgil/ffxiv_bossmod/blob/83cc0b9ee879bab77a9fa3bc37d87de633feeea9/BossMod.Ultimate/Endwalker/Ultimate/DSW2/DSW2.cs)。每碼換算為 37.5/21 場景單位。一般跑速和疾跑採社群模型 6 和 7.8 碼/秒。用 pace_test.gd 在固定 60 FPS 測量加速後一秒位移。AI 的路線控制與玩家跑速分開。
