using System.Windows.Forms;

namespace QuickTerm;

internal static class Program
{
    [STAThread]
    private static void Main(string[] args)
    {
        ApplicationConfiguration.Initialize();

        // 命令行直开：QuickTerm.exe "D:\Projects"
        if (args.Length > 0 && Directory.Exists(args[0]))
        {
            string target = Path.GetFullPath(args[0]);
            if (TerminalLauncher.Open(target))
            {
                return;
            }
        }

        Application.Run(new MainForm());
    }
}
