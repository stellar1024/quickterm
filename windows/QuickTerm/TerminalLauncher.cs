using System.Diagnostics;

namespace QuickTerm;

/// <summary>
/// 在指定目录中打开终端。优先 Windows Terminal，其次 PowerShell，最后 cmd。
/// 打开后只显示目录路径和提示符，不保留任何命令操作记录。
/// </summary>
internal static class TerminalLauncher
{
    public static bool Open(string directory)
    {
        string target;
        try
        {
            target = Path.GetFullPath(directory);
        }
        catch
        {
            return false;
        }
        if (!Directory.Exists(target))
        {
            return false;
        }

        if (TryWindowsTerminal(target)) return true;
        if (TryPowerShell(target)) return true;
        return TryCmd(target);
    }

    private static bool TryWindowsTerminal(string directory)
    {
        string? wt = FindOnPath("wt.exe");
        if (wt is null)
        {
            string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            string alias = Path.Combine(local, @"Microsoft\WindowsApps\wt.exe");
            if (File.Exists(alias)) wt = alias;
        }
        if (wt is null) return false;

        // 新窗口 + 直接以目标目录作为起始目录；终端只显示提示符，不会出现 cd 等记录。
        string arguments = "-w new new-tab --startingDirectory " + QuoteArgument(directory);
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = wt,
                Arguments = arguments,
                WorkingDirectory = directory,
                UseShellExecute = true
            };
            Process.Start(psi);
            return true;
        }
        catch
        {
            return false;
        }
    }

    private static bool TryPowerShell(string directory)
    {
        string systemDir = Environment.GetFolderPath(Environment.SpecialFolder.System);
        string fullPath = Path.Combine(systemDir, @"WindowsPowerShell\v1.0\powershell.exe");
        string exe = File.Exists(fullPath) ? fullPath : "powershell.exe";

        string escaped = directory.Replace("'", "''");
        string script =
            $"Set-Location -LiteralPath '{escaped}'; " +
            "Clear-Host; " +
            "Write-Host (Get-Location).Path -ForegroundColor Cyan";

        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = exe,
                WorkingDirectory = directory,
                UseShellExecute = false,
                CreateNoWindow = false
            };
            psi.ArgumentList.Add("-NoLogo");
            psi.ArgumentList.Add("-NoExit");
            psi.ArgumentList.Add("-Command");
            psi.ArgumentList.Add(script);
            Process.Start(psi);
            return true;
        }
        catch
        {
            return false;
        }
    }

    private static bool TryCmd(string directory)
    {
        try
        {
            string escaped = directory.Replace("\"", "");
            var psi = new ProcessStartInfo
            {
                FileName = "cmd.exe",
                Arguments = "/K cd /d \"" + escaped + "\" & cls & echo \"" + escaped + "\"",
                WorkingDirectory = directory,
                UseShellExecute = true
            };
            Process.Start(psi);
            return true;
        }
        catch
        {
            return false;
        }
    }

    private static string QuoteArgument(string value)
    {
        // 仅盘符根目录（如 C:\）不以引号包裹，避免结尾反斜杠转义引号。
        if (value.Length == 3 && value[1] == ':' && value[2] == '\\')
        {
            return value;
        }
        return "\"" + value + "\"";
    }

    private static string? FindOnPath(string fileName)
    {
        string? path = Environment.GetEnvironmentVariable("PATH");
        if (string.IsNullOrEmpty(path)) return null;
        foreach (string dir in path.Split(Path.PathSeparator, StringSplitOptions.RemoveEmptyEntries))
        {
            try
            {
                string candidate = Path.Combine(dir.Trim().Trim('"'), fileName);
                if (File.Exists(candidate)) return candidate;
            }
            catch
            {
                // 忽略非法的 PATH 项
            }
        }
        return null;
    }
}
