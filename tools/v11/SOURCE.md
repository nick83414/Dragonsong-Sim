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
