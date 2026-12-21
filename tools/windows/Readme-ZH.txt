Dragonsong Sim 繁體中文與 TUUFLESS 測試版 V3

1. 關閉遊戲，解壓縮至原版 dsr-sim.exe 和 dsr-sim.pck 所在資料夾，取代舊 Start-ZH.bat。
2. 使用 v1.1 的玩家請先執行 Get-Assets.bat，按 Y 確認。
   這會從原作者 GitHub 下載 v1.0.7 ZIP（約 234 MiB），檢查 SHA-256 後只取出 dsr_sim.pck（約 386 MiB）。
   不會執行下載的舊版 EXE，不會覆寫既有 PCK。若已有相容的 dsr_sim.pck，可跳過此步驟。
   也可以自行下載以下檔案並只解壓 dsr_sim.pck：
   https://github.com/WCGH/Dragonsong-Sim/releases/download/v1.0.7/dragonsong-sim-v1.0.7.zip
   注意底線與連字號不同，請保留原本的 dsr-sim.pck，不要改名。
3. 執行 Start-ZH.bat，會在同目錄複製原版 dsr-sim.exe 為 dsr-zh-v3.exe。
   設定 → 預設攻略 → TUUFLESS 中文版。切換攻略會重設攻略相關的個別選項。
4. 直接執行 dsr-sim.exe 可回到原版。繁中設定在 %APPDATA%\DSR Sim zh-TW。

如遇錯誤，請提供錯誤畫面及 %APPDATA%\DSR Sim zh-TW\logs\godot.log（若有），分享前請遮蔽個人路徑。
本補丁依據公開原始碼製作，未包含原版執行檔與素材包。P7 僅有百京核爆劍練習。
修改後的程式原始碼及授權條款位於補丁 PCK 的 tw/、LICENSE 與 README.md。
