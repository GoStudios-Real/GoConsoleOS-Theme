using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.IO.Compression;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace GoConsoleOS
{
    static class Native
    {
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);

        [DllImport("user32.dll")]
        public static extern bool SetProcessDPIAware();
    }

    public class ApplyForm : Form
    {
        private readonly Button btnApply;
        private readonly Button btnRevert;
        private readonly TextBox log;
        private readonly Label status;
        private readonly string root;
        public string? AutoMode;

        public ApplyForm()
        {
            root = Path.GetDirectoryName(Application.ExecutablePath);
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.ResizeRedraw | ControlStyles.OptimizedDoubleBuffer, true);
            BackColor = Color.FromArgb(10, 15, 30);
            ForeColor = Color.FromArgb(232, 232, 245);
            Font = new Font("Segoe UI", 9F);
            Text = "GoConsoleOS Theme";
            try { Icon = new Icon(P("apply.ico")); } catch { }
            ClientSize = new Size(460, 460);
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;

            var title = new Label
            {
                Text = "GoConsoleOS",
                ForeColor = Color.FromArgb(0, 201, 219),
                BackColor = Color.Transparent,
                Font = new Font("Segoe UI", 20F, FontStyle.Bold),
                AutoSize = false,
                TextAlign = ContentAlignment.MiddleCenter,
                Bounds = new Rectangle(0, 14, ClientSize.Width, 40)
            };
            var sub = new Label
            {
                Text = "Windows 11 console theme  |  stock Windows underneath",
                ForeColor = Color.FromArgb(122, 128, 160),
                BackColor = Color.Transparent,
                Font = new Font("Segoe UI", 8.5F),
                AutoSize = false,
                TextAlign = ContentAlignment.MiddleCenter,
                Bounds = new Rectangle(0, 52, ClientSize.Width, 18)
            };

            log = new TextBox
            {
                Multiline = true,
                ReadOnly = true,
                ScrollBars = ScrollBars.Vertical,
                BackColor = Color.FromArgb(7, 11, 22),
                ForeColor = Color.FromArgb(165, 178, 205),
                BorderStyle = BorderStyle.FixedSingle,
                Font = new Font("Consolas", 8.5F),
                Bounds = new Rectangle(20, 84, ClientSize.Width - 40, 260)
            };

            btnApply = MakeButton("Apply GoConsoleOS", 20, 362, ClientSize.Width - 40, 42);
            btnRevert = MakeButton("Revert to stock Windows 11", 20, 410, ClientSize.Width - 40, 38);
            btnApply.Click += (s, e) => Run("apply");
            btnRevert.Click += (s, e) => Run("revert");

            status = new Label
            {
                Text = "",
                ForeColor = Color.FromArgb(0, 201, 219),
                BackColor = Color.Transparent,
                Font = new Font("Segoe UI", 8.5F, FontStyle.Bold),
                AutoSize = false,
                TextAlign = ContentAlignment.MiddleCenter,
                Bounds = new Rectangle(0, 430, ClientSize.Width, 20)
            };

            Controls.Add(title);
            Controls.Add(sub);
            Controls.Add(log);
            Controls.Add(btnApply);
            Controls.Add(btnRevert);
            Controls.Add(status);

            Shown += (s, e) =>
            {
                if (AutoMode != null) Run(AutoMode);
            };
        }

        private Button MakeButton(string text, int x, int y, int w, int h)
        {
            var b = new Button
            {
                Text = text,
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(0, 201, 219),
                ForeColor = Color.FromArgb(10, 15, 30),
                Font = new Font("Segoe UI", 10F, FontStyle.Bold),
                Bounds = new Rectangle(x, y, w, h),
                Cursor = Cursors.Hand
            };
            b.FlatAppearance.BorderSize = 0;
            b.FlatAppearance.MouseOverBackColor = Color.FromArgb(60, 220, 235);
            return b;
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            using (var brush = new LinearGradientBrush(ClientRectangle, Color.FromArgb(10, 15, 30), Color.FromArgb(14, 26, 42), 90F))
                e.Graphics.FillRectangle(brush, ClientRectangle);
        }

        private void Log(string msg)
        {
            if (InvokeRequired) { BeginInvoke(new Action<string>(Log), msg); return; }
            log.AppendText(msg + Environment.NewLine);
            log.SelectionStart = log.TextLength;
            log.ScrollToCaret();
        }

        private void SetStatus(string msg) { status.Text = msg; }

        private void Run(string mode)
        {
            btnApply.Enabled = false;
            btnRevert.Enabled = false;
            log.Clear();
            Thread t = new Thread(() =>
            {
                try
                {
                    if (mode == "apply") ApplyAll();
                    else RevertAll();
                    SetStatus(mode == "apply" ? "Applied. Lock (Win+L) to see lock screen." : "Reverted to stock Windows 11.");
                }
                catch (Exception ex)
                {
                    Log("ERROR: " + ex.Message);
                    SetStatus("Error - see log");
                }
                finally
                {
                    BeginInvoke(new Action(() => { btnApply.Enabled = true; btnRevert.Enabled = true; }));
                }
            });
            t.IsBackground = true;
            t.Start();
        }

        private string P(string file) { return Path.Combine(root, file); }
        private string InstalledTheme { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\Windows\Themes\GoConsoleOS.theme"); } }
        private string LockImage { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"GoConsoleOS\lock-screen.png"); } }

        private void SetDword(string hive, string name, int value)
        {
            using (var k = Registry.CurrentUser.OpenSubKey(hive, true))
            {
                if (k != null) { k.SetValue(name, value, RegistryValueKind.DWord); return; }
            }
            Registry.CurrentUser.CreateSubKey(hive).Close();
            using (var k = Registry.CurrentUser.OpenSubKey(hive, true))
            {
                if (k != null) k.SetValue(name, value, RegistryValueKind.DWord);
            }
        }

        private void SetString(string hive, string name, string value)
        {
            using (var k = Registry.CurrentUser.OpenSubKey(hive, true))
            {
                if (k != null) { k.SetValue(name, value, RegistryValueKind.String); return; }
            }
            Registry.CurrentUser.CreateSubKey(hive).Close();
            using (var k = Registry.CurrentUser.OpenSubKey(hive, true))
            {
                if (k != null) k.SetValue(name, value, RegistryValueKind.String);
            }
        }

        private void DeleteValue(string hive, string name)
        {
            using (var k = Registry.CurrentUser.OpenSubKey(hive, true))
            {
                if (k != null) k.DeleteValue(name, false);
            }
        }

        private void ApplyAll()
        {
            Log("[theme] installing theme files...");
            string[] themeFiles = { "GoConsoleOS.theme", "GoConsoleOS-Contrast.theme" };
            string installedFolder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\Windows\Themes");
            Directory.CreateDirectory(installedFolder);
            string wallpaperPath = P(@"wallpapers\GoConsoleOS-1080p.png");
            foreach (var themeFile in themeFiles)
            {
                string source = P(themeFile);
                if (!File.Exists(source))
                {
                    Log("missing theme: " + themeFile);
                    continue;
                }
                string content = File.ReadAllText(source, Encoding.UTF8).Replace("%WALLPAPER%", wallpaperPath);
                string dest = Path.Combine(installedFolder, themeFile);
                File.WriteAllText(dest, content, Encoding.Unicode);
                Log("theme -> " + dest);
            }
            Log("[dark mode] ...");
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 0);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemUsesLightTheme", 0);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "ColorPrevalence", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemColorMode", 0);

            Log("[accent] cyan #00C9DB...");
            SetDword(@"Software\Microsoft\Windows\DWM", "AccentColor", 0x00DBC900);
            SetDword(@"Software\Microsoft\Windows\DWM", "ColorPrevalence", 1);
            SetDword(@"Software\Microsoft\Windows\DWM", "ColorizationColor", unchecked((int)0xFFDBC900));
            SetDword(@"Software\Microsoft\Windows\DWM", "ColorizationColorBalance", 0);

            Log("[wallpaper] ...");
            SetString(@"Control Panel\Desktop", "Wallpaper", wallpaperPath);
            SetString(@"Control Panel\Desktop", "WallpaperStyle", "10");
            SetString(@"Control Panel\Desktop", "TileWallpaper", "0");
            Native.SystemParametersInfo(0x0014, 0, wallpaperPath, 0x01 | 0x02);

            Log("[classic colors] window chrome...");
            SetString(@"Control Panel\Colors", "Background", "10 15 30");
            SetString(@"Control Panel\Colors", "ActiveTitle", "0 201 219");
            SetString(@"Control Panel\Colors", "Window", "15 20 40");

            Log("[lock screen] ...");
            Directory.CreateDirectory(Path.GetDirectoryName(LockImage));
            File.Copy(wallpaperPath, LockImage, true);
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Personalization", "LockScreenImage", LockImage);
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Personalization", "LockScreenImages", LockImage);

            Log("[pointer] cyan cursor...");
            SetDword(@"Software\Microsoft\Accessibility", "CursorType", 6);
            SetDword(@"Software\Microsoft\Accessibility", "CursorColor", 0x00DBC900);

            Log("[text cursor] cyan indicator + thickness...");
            SetString(@"Software\Microsoft\Windows NT\CurrentVersion\Accessibility", "Configuration", "cursorindicator");
            SetDword(@"Software\Microsoft\Accessibility\CursorIndicator", "IndicatorType", 2);
            SetDword(@"Software\Microsoft\Accessibility\CursorIndicator", "IndicatorColor", 0x00DBC900);
            SetDword(@"Control Panel\Desktop", "CaretWidth", 2);

            Log("[transparency] taskbar/start acrylic...");
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "EnableTransparency", 1);

            Log("[accent lock] keep blue-purple glow (no auto-colorization)...");
            SetDword(@"Control Panel\Desktop", "AutoColorization", 0);
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "StartColorMenu", "0x00AAB8FF");
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorMenu", "0x00AAB8FF");
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorInactive", "0x00070B12");
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColor", "0x00AAB8FF");
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorDark", "0x00070B12");

            Log("[taskbar accent] wallpaper-matched blue-purple taskbar...");
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "ColorPrevalence", 1);
            SetDword(@"Software\Microsoft\Windows\DWM", "ColorPrevalence", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "TaskbarMn", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "TaskbarAcrylicOpacity", 0);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "UseOLEDTaskbarTransparency", 1);
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "StartColorMenu", "0x00AAB8FF");
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorMenu", "0x00AAB8FF");
            SetString(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorInactive", "0x00070B12");
            try
            {
                using (var hklm = Registry.LocalMachine.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", true))
                {
                    if (hklm != null)
                    {
                        hklm.SetValue("UseOLEDTaskbarTransparency", 1, RegistryValueKind.DWord);
                        hklm.SetValue("TaskbarAcrylicOpacity", 0, RegistryValueKind.DWord);
                    }
                }
            }
            catch { Log("OLED taskbar transparency needs admin - skipped (cosmetic)"); }

            Log("[high contrast theme] installing GoConsoleOS Contrast...");
            InstallContrastTheme();

            Log("[taskbar] alignment, combine, clock seconds, hide extras...");
            ApplyTaskbar();

            Log("[explorer] show extensions + hidden files...");
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "HideFileExt", 0);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "Hidden", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "ShowSuperHidden", 1);

            Log("[start menu] hide Recommended...");
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "Start_ShowRecommended", 0);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "Start_IrisRecommendations", 0);

            Log("[sounds] generating chimes...");
            GenerateSounds();
            WireSounds();

            Log("[terminal] GoConsoleOS profile...");
            ApplyTerminal();

            Log("[activate] theme files in place (apply via Settings if desired)...");
            Log("[refresh] restarting explorer...");
            RestartExplorer();

            Log("[final] re-assert blue-purple accent...");
            SetDword(@"Software\Microsoft\Windows\DWM", "AccentColor", 0x00AAB8FF);
            SetDword(@"Software\Microsoft\Windows\DWM", "ColorPrevalence", 1);
            SetDword(@"Software\Microsoft\Windows\DWM", "ColorizationColor", unchecked((int)0xFFAAB8FF));
            SetDword(@"Control Panel\Desktop", "AutoColorization", 0);
            Native.SystemParametersInfo(0x0014, 0, P(@"wallpapers\GoConsoleOS-1080p.png"), 0x01 | 0x02);
            Log("Done.");
        }

        private void RevertAll()
        {
            Log("[revert] restoring defaults...");
            string installedFolder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\Windows\Themes");
            string contrastDest = Path.Combine(installedFolder, "GoConsoleOS-Contrast.theme");
            if (File.Exists(InstalledTheme)) { File.Delete(InstalledTheme); Log("removed theme file"); }
            if (File.Exists(contrastDest)) { File.Delete(contrastDest); Log("removed contrast theme"); }

            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemUsesLightTheme", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "ColorPrevalence", 0);
            DeleteValue(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemColorMode");

            DeleteValue(@"Software\Microsoft\Windows\DWM", "AccentColor");
            DeleteValue(@"Software\Microsoft\Windows\DWM", "ColorPrevalence");
            DeleteValue(@"Software\Microsoft\Windows\DWM", "ColorizationColor");
            DeleteValue(@"Software\Microsoft\Windows\DWM", "ColorizationColorBalance");

            SetString(@"Control Panel\Desktop", "Wallpaper", "");
            Native.SystemParametersInfo(0x0014, 0, "", 0x01 | 0x02);

            DeleteValue(@"Software\Microsoft\Windows\CurrentVersion\Personalization", "LockScreenImage");
            DeleteValue(@"Software\Microsoft\Windows\CurrentVersion\Personalization", "LockScreenImages");

            DeleteValue(@"Software\Microsoft\Accessibility", "CursorType");
            DeleteValue(@"Software\Microsoft\Accessibility", "CursorColor");

            DeleteValue(@"Software\Microsoft\Windows NT\CurrentVersion\Accessibility", "Configuration");
            DeleteValue(@"Software\Microsoft\Accessibility\CursorIndicator", "IndicatorType");
            DeleteValue(@"Software\Microsoft\Accessibility\CursorIndicator", "IndicatorColor");
            DeleteValue(@"Control Panel\Desktop", "CaretWidth");

            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "EnableTransparency", 1);
            DeleteValue(@"Control Panel\Desktop", "AutoColorization");
            DeleteValue(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "StartColorMenu");
            DeleteValue(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorMenu");
            DeleteValue(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorInactive");

            Log("[revert] taskbar, explorer, contrast theme...");
            string adv = @"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
            DeleteValue(adv, "TaskbarAl");
            DeleteValue(adv, "TaskbarGlomLevel");
            DeleteValue(adv, "ShowSecondsInSystemClock");
            DeleteValue(adv, "ShowTaskViewButton");
            DeleteValue(adv, "ShowCopilotButton");
            DeleteValue(adv, "ShowWidgetsButton");
            DeleteValue(adv, "ShowChatButton");
            DeleteValue(adv, "ShowCortanaButton");
            DeleteValue(adv, "HideFileExt");
            DeleteValue(adv, "Hidden");
            DeleteValue(adv, "ShowSuperHidden");
            string contrastThemePath = Path.Combine(Path.GetDirectoryName(InstalledTheme), "GoConsoleOS-Contrast.theme");
            if (File.Exists(contrastThemePath)) { File.Delete(contrastThemePath); Log("removed contrast theme"); }

            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "Start_ShowRecommended", 1);
            SetDword(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "Start_IrisRecommendations", 1);

            Log("[revert] default sound scheme...");
            RevertSounds();

            Log("[refresh] restarting explorer...");
            RestartExplorer();
            Log("Done.");
        }

        private void GenerateSounds()
        {
            Directory.CreateDirectory(P("sounds"));
            WriteWav(P(@"sounds\startup.wav"), new int[] { 523, 784, 1046 }, new int[] { 180, 180, 260 }, 0.20);
            WriteWav(P(@"sounds\notify.wav"), new int[] { 880 }, new int[] { 140 }, 0.22);
            WriteWav(P(@"sounds\asterisk.wav"), new int[] { 1046 }, new int[] { 160 }, 0.20);
            WriteWav(P(@"sounds\warn.wav"), new int[] { 523, 392 }, new int[] { 160, 200 }, 0.22);
            WriteWav(P(@"sounds\error.wav"), new int[] { 330, 262, 196 }, new int[] { 180, 180, 280 }, 0.24);
            WriteWav(P(@"sounds\uac.wav"), new int[] { 1046, 1318 }, new int[] { 120, 180 }, 0.20);
        }

        private void WriteWav(string path, int[] freqs, int[] durs, double volume)
        {
            int sampleRate = 44100;
            long total = 0;
            foreach (int d in durs) total += (long)(sampleRate * d / 1000.0);
            using (var ms = new MemoryStream())
            using (var w = new BinaryWriter(ms))
            {
                w.Write(Encoding.ASCII.GetBytes("RIFF"));
                w.Write((int)(36 + total * 2));
                w.Write(Encoding.ASCII.GetBytes("WAVE"));
                w.Write(Encoding.ASCII.GetBytes("fmt "));
                w.Write(16); w.Write((short)1); w.Write((short)1);
                w.Write(sampleRate); w.Write(sampleRate * 2);
                w.Write((short)2); w.Write((short)16);
                w.Write(Encoding.ASCII.GetBytes("data"));
                w.Write((int)(total * 2));
                int pos = 0;
                for (int i = 0; i < freqs.Length; i++)
                {
                    int n = (int)(sampleRate * durs[i] / 1000.0);
                    for (int j = 0; j < n; j++)
                    {
                        double env = 1.0;
                        if (j < n * 0.08) env = j / (double)(n * 0.08);
                        else if (j > n * 0.8) env = 1.0 - ((j - n * 0.8) / (double)(n * 0.2));
                        double t = (double)pos / sampleRate;
                        double attack = Math.Min(1.0, t / 0.005);
                        short s = (short)(Math.Sin(2 * Math.PI * freqs[i] * t) * volume * 32767 * attack * env);
                        w.Write(s);
                        pos++;
                    }
                }
                File.WriteAllBytes(path, ms.ToArray());
            }
        }

        private void WireSounds()
        {
            string baseKey = @"AppEvents\Schemes\Apps\.Default";
            string[] events = { "SystemStart", "SystemNotification", "SystemAsterisk", "SystemExclamation", "SystemHand", "WindowsUAC", "DeviceConnect", "DeviceDisconnect", "SystemLogon", "SystemLogoff" };
            string[] files = { "startup.wav", "notify.wav", "asterisk.wav", "warn.wav", "error.wav", "uac.wav", "notify.wav", "warn.wav", "startup.wav", "warn.wav" };
            for (int i = 0; i < events.Length; i++)
            {
                string wav = P(@"sounds\" + files[i]);
                string key = baseKey + "\\" + events[i] + "\\.current";
                Registry.CurrentUser.CreateSubKey(key).SetValue(null, wav, RegistryValueKind.String);
            }
        }

        private void InstallContrastTheme()
        {
            string src = P("GoConsoleOS-Contrast.theme");
            if (!File.Exists(src)) { Log("contrast theme file missing - skipping"); return; }
            string content = File.ReadAllText(src, Encoding.UTF8);
            content = content.Replace("%WALLPAPER%", P(@"wallpapers\GoConsoleOS-1080p.png"));
            string dest = Path.Combine(Path.GetDirectoryName(InstalledTheme), "GoConsoleOS-Contrast.theme");
            File.WriteAllText(dest, content, Encoding.Unicode);
            Log("contrast theme -> " + dest);
        }

        private void ApplyTaskbar()
        {
            string adv = @"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
            string accent = @"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent";
            SetDword(adv, "TaskbarAl", 0);
            SetDword(adv, "TaskbarGlomLevel", 2);
            SetDword(adv, "ShowSecondsInSystemClock", 1);
            SetDword(adv, "ShowTaskViewButton", 0);
            SetDword(adv, "ShowCopilotButton", 0);
            SetDword(adv, "ShowWidgetsButton", 0);
            SetDword(adv, "ShowChatButton", 0);
            SetDword(adv, "ShowCortanaButton", 0);
            SetString(accent, "StartColorMenu", "0x00DBC900");
            SetString(accent, "AccentColorMenu", "0x00DBC900");
            SetString(accent, "AccentColorInactive", "0x00151F36");
            SetString(accent, "AccentColor", "0x00DBC900");
            SetString(accent, "AccentColorDark", "0x00151F36");
            SetString(accent, "AccentColorLight", "0x00DBC900");
            SetDword(adv, "TaskbarAcrylicOpacity", 0);
            SetDword(adv, "UseOLEDTaskbarTransparency", 1);
        }

        private void RevertSounds()
        {
            string baseKey = @"AppEvents\Schemes\Apps\.Default";
            string[] events = { "SystemStart", "SystemNotification", "SystemAsterisk", "SystemExclamation", "SystemHand", "WindowsUAC", "DeviceConnect", "DeviceDisconnect", "SystemLogon", "SystemLogoff" };
            foreach (string e in events)
            {
                using (var k = Registry.CurrentUser.OpenSubKey(baseKey + "\\" + e + "\\.current", true))
                {
                    if (k != null) k.DeleteValue(null, false);
                }
            }
        }

        private void ApplyTerminal()
        {
            string settingsPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                @"Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json");
            if (!File.Exists(settingsPath)) { Log("terminal settings.json not found - skipping"); return; }

            var rootNode = JsonNode.Parse(File.ReadAllText(settingsPath))?.AsObject();
            if (rootNode == null) { Log("terminal settings.json invalid - skipping"); return; }

            var profiles = rootNode["profiles"]?.AsObject();
            if (profiles == null) { Log("terminal profiles missing - skipping"); return; }
            var list = profiles["list"]?.AsArray();
            if (list == null) { Log("terminal profile list missing - skipping"); return; }

            string profileGuid = "{a5c9d1c0-0a0f-4e00-9a5c-00dbc90011a5}";
            bool exists = false;
            foreach (var item in list)
            {
                if (item is JsonObject d && d["guid"]?.ToString() == profileGuid) { exists = true; break; }
            }
            if (!exists)
            {
                var profile = new JsonObject
                {
                    ["accentColor"] = "#00C9DB",
                    ["closeOnExit"] = "automatic",
                    ["commandline"] = "%SystemRoot%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
                    ["guid"] = profileGuid,
                    ["hidden"] = false,
                    ["icon"] = P("terminal-icon.png"),
                    ["name"] = "GoConsoleOS",
                    ["colorScheme"] = "GoConsoleOS",
                    ["opacity"] = 95,
                    ["padding"] = "12, 12, 12, 12",
                    ["useAcrylic"] = true
                };
                list.Add(profile);
            }

            string cmdGuid = "{0caa0dad-35be-5f56-a8ff-00dbC900abcd}";
            bool cmdExists = false;
            foreach (var item in list)
            {
                if (item is JsonObject d && d["guid"]?.ToString() == cmdGuid) { cmdExists = true; break; }
            }
            if (!cmdExists)
            {
                var cmdProfile = new JsonObject
                {
                    ["accentColor"] = "#00C9DB",
                    ["commandline"] = "%SystemRoot%\\System32\\cmd.exe",
                    ["guid"] = cmdGuid,
                    ["hidden"] = false,
                    ["icon"] = P("terminal-icon.png"),
                    ["name"] = "GoConsoleOS (Cmd)",
                    ["colorScheme"] = "GoConsoleOS",
                    ["opacity"] = 95,
                    ["padding"] = "12, 12, 12, 12",
                    ["useAcrylic"] = true
                };
                list.Add(cmdProfile);
            }

            var schemes = rootNode["schemes"] as JsonArray;
            if (schemes == null)
            {
                schemes = new JsonArray();
                rootNode["schemes"] = schemes;
            }
            bool schemeExists = false;
            foreach (var item in schemes)
            {
                if (item is JsonObject d && d["name"]?.ToString() == "GoConsoleOS") { schemeExists = true; break; }
            }
            if (!schemeExists)
            {
                var scheme = new JsonObject
                {
                    ["name"] = "GoConsoleOS",
                    ["background"] = "#0A0F1E",
                    ["foreground"] = "#E8E8F5",
                    ["cursorColor"] = "#00C9DB",
                    ["selectionBackground"] = "#1B2A44",
                    ["black"] = "#0A0F1E",
                    ["red"] = "#E6514D",
                    ["green"] = "#2EA681",
                    ["yellow"] = "#E0AF68",
                    ["blue"] = "#4C9AFF",
                    ["purple"] = "#A68BE0",
                    ["cyan"] = "#00C9DB",
                    ["white"] = "#D6D6E0",
                    ["brightBlack"] = "#5A6078",
                    ["brightRed"] = "#FF6B64",
                    ["brightGreen"] = "#57D9A3",
                    ["brightYellow"] = "#FFD580",
                    ["brightBlue"] = "#66B3FF",
                    ["brightPurple"] = "#C9A8FF",
                    ["brightCyan"] = "#00C9DB",
                    ["brightWhite"] = "#F2F2F8"
                };
                schemes.Add(scheme);
            }

            rootNode["defaultProfile"] = profileGuid;
            File.WriteAllText(settingsPath, rootNode.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
            Log("terminal updated (GoConsoleOS profile + scheme)");
        }

        private void RestartExplorer()
        {
            foreach (var p in Process.GetProcessesByName("explorer"))
            {
                try { p.Kill(); } catch { }
            }
            Thread.Sleep(1500);
            Process.Start("explorer.exe");
        }
    }

    static class Program
    {
        [STAThread]
        static void Main()
        {
            Native.SetProcessDPIAware();
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            var form = new ApplyForm();
            string[] args = Environment.GetCommandLineArgs();
            for (int i = 1; i < args.Length; i++)
            {
                if (args[i] == "--apply") { form.AutoMode = "apply"; break; }
                if (args[i] == "--revert") { form.AutoMode = "revert"; break; }
            }
            Application.Run(form);
        }
    }
}
