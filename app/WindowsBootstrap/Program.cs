using System.Text.Json;

// HAS-003 prototype: read-only. No installation, backups, or persisted changes.
internal static class Program
{
    private static readonly string[] GroupOrder = ["essential", "development", "optional"];
    private static readonly string[] ConfigOrder = ["powershell-profile", "windows-terminal", "nerd-fonts", "ps-colorscripts", "development-settings"];

    private static int Main(string[] args)
    {
        try
        {
            string root = FindProjectRoot();
            using JsonDocument document = JsonDocument.Parse(File.ReadAllText(Path.Combine(root, "machines", "thinkpad-t490.json")));
            JsonElement profile = document.RootElement;
            if (profile.GetProperty("machineId").GetString() != "thinkpad-t490")
                throw new InvalidDataException("Expected ThinkPad T490 profile.");

            HashSet<string> groups = ReadDefaults(profile, "packageGroups", GroupOrder);
            HashSet<string> configs = ReadDefaults(profile, "configurationSets", ConfigOrder);
            bool scripted = args.Length > 0;
            if (scripted)
            {
                // Non-interactive, read-only contract test mode. Explicit lists replace defaults.
                if (args.Length != 5 || args[0] != "--plan" || args[1] != "--groups" || args[3] != "--configs")
                {
                    Console.Error.WriteLine("Usage: --plan --groups essential,development --configs powershell-profile,windows-terminal (use '-' for none)");
                    return 2;
                }
                groups = ParseSelection(args[2], GroupOrder);
                configs = ParseSelection(args[4], ConfigOrder);
            }
            else
            {
                Console.WriteLine("Windows Bootstrap | ThinkPad T490 | HAS-003 READ ONLY");
                Console.WriteLine("No installation or backup will be performed.\n");
                if (!Choose("Package categories", GroupOrder, groups, ["E", "D", "O"])) return 2;
                if (!Choose("Configuration sets", ConfigOrder, configs, ["1", "2", "3", "4", "5"])) return 2;
            }

            // The effective plan is printed only; the profile is never modified.
            Console.WriteLine("\nEffective plan (not saved):");
            Console.WriteLine(JsonSerializer.Serialize(new
            {
                machineId = "thinkpad-t490",
                selectedPackageGroups = GroupOrder.Where(groups.Contains).ToArray(),
                selectedConfigurationSets = ConfigOrder.Where(configs.Contains).ToArray()
            }, new JsonSerializerOptions { WriteIndented = true }));
            return 0;
        }
        catch (Exception ex) when (ex is IOException or JsonException or InvalidDataException or ArgumentException)
        {
            Console.Error.WriteLine("[FAIL] " + ex.Message);
            return 1;
        }
    }

    private static HashSet<string> ReadDefaults(JsonElement profile, string property, string[] allowed)
    {
        var selected = new HashSet<string>(StringComparer.Ordinal);
        foreach (JsonElement value in profile.GetProperty(property).EnumerateArray())
        {
            string name = value.GetString() ?? throw new InvalidDataException("Null selection.");
            if (!allowed.Contains(name, StringComparer.Ordinal) || !selected.Add(name))
                throw new InvalidDataException("Unknown or repeated profile entry: " + name);
        }
        return selected;
    }

    private static HashSet<string> ParseSelection(string input, string[] allowed)
    {
        var selected = new HashSet<string>(StringComparer.Ordinal);
        if (input == "-") return selected;
        foreach (string item in input.Split(','))
        {
            if (!allowed.Contains(item, StringComparer.Ordinal) || !selected.Add(item))
                throw new ArgumentException("Unknown or duplicate selection: " + item);
        }
        return selected;
    }

    private static bool Choose(string title, string[] items, HashSet<string> selected, string[] keys)
    {
        while (true)
        {
            Console.WriteLine("\n" + title + " (Enter=confirm, Esc=cancel):");
            for (int i = 0; i < items.Length; i++)
                Console.WriteLine($" [{(selected.Contains(items[i]) ? 'x' : ' ')}] {keys[i]} - {items[i]}");
            ConsoleKeyInfo key = Console.ReadKey(intercept: true);
            if (key.Key == ConsoleKey.Escape) { Console.WriteLine("Cancelled; nothing saved."); return false; }
            if (key.Key == ConsoleKey.Enter) return true;
            for (int i = 0; i < keys.Length; i++)
            {
                if (!string.Equals(key.KeyChar.ToString(), keys[i], StringComparison.OrdinalIgnoreCase)) continue;
                if (!selected.Add(items[i])) selected.Remove(items[i]);
                break;
            }
        }
    }

    private static string FindProjectRoot()
    {
        foreach (string start in new[] { Directory.GetCurrentDirectory(), AppContext.BaseDirectory })
        {
            DirectoryInfo? directory = new(start);
            while (directory is not null)
            {
                if (File.Exists(Path.Combine(directory.FullName, "machines", "thinkpad-t490.json")))
                    return directory.FullName;
                directory = directory.Parent;
            }
        }
        throw new FileNotFoundException("Project root not found. Run from the repository or a build inside it.");
    }
}
