using System.Text.Json;
using Spectre.Console;

// HAS-003 prototype: read-only. No installation, backups, or persisted changes.
internal static class Program
{
    private static readonly string[] GroupOrder = ["essential", "development", "optional"];
    private static readonly string[] ConfigOrder = ["powershell-profile", "windows-terminal", "nerd-fonts", "ps-colorscripts", "development-settings"];
    private static readonly string[] GroupKeys = ["E", "D", "O"];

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
            string[] availableConfigs = ReadProfileValues(profile, "configurationSets", ConfigOrder);
            HashSet<string> configs = new(availableConfigs, StringComparer.Ordinal);
            bool scripted = args.Length > 0;
            if (scripted)
            {
                // Non-interactive, read-only contract test mode. Explicit lists replace defaults.
                if (args.Length != 5 || args[0] != "--plan" || args[1] != "--groups" || args[3] != "--configs")
                {
                    WriteError("[yellow]Usage:[/] --plan --groups essential,development --configs powershell-profile,windows-terminal (use '-' for none)");
                    return 2;
                }
                groups = ParseSelection(args[2], GroupOrder);
                configs = ParseSelection(args[4], availableConfigs);
            }
            else
            {
                ShowHeader();
                if (!Choose("Application groups", GroupOrder, groups, GroupKeys)) return 2;
                string[] configKeys = Enumerable.Range(1, availableConfigs.Length)
                    .Select(index => index.ToString())
                    .ToArray();
                if (!Choose("Configuration sets", availableConfigs, configs, configKeys)) return 2;
                ShowSummary(groups, configs, availableConfigs);
            }

            // The effective plan is printed only; the profile is never modified.
            if (!scripted)
                AnsiConsole.MarkupLine("\n[blue]Effective plan (not saved):[/]");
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
            WriteError($"[red]FAIL[/] {Markup.Escape(ex.Message)}");
            return 1;
        }
    }

    private static void WriteError(string message)
    {
        IAnsiConsole errorConsole = AnsiConsole.Create(new AnsiConsoleSettings
        {
            Out = new AnsiConsoleOutput(Console.Error)
        });
        errorConsole.MarkupLine(message);
    }

    private static HashSet<string> ReadDefaults(JsonElement profile, string property, string[] allowed)
    {
        return new HashSet<string>(ReadProfileValues(profile, property, allowed), StringComparer.Ordinal);
    }

    private static string[] ReadProfileValues(JsonElement profile, string property, string[] allowed)
    {
        var selected = new List<string>();
        var seen = new HashSet<string>(StringComparer.Ordinal);
        foreach (JsonElement value in profile.GetProperty(property).EnumerateArray())
        {
            string name = value.GetString() ?? throw new InvalidDataException("Null selection.");
            if (!allowed.Contains(name, StringComparer.Ordinal) || !seen.Add(name))
                throw new InvalidDataException("Unknown or repeated profile entry: " + name);
            selected.Add(name);
        }
        return selected.ToArray();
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
        if (items.Length != keys.Length)
            throw new InvalidDataException("Selection labels and keys do not match.");

        while (true)
        {
            var table = new Table()
                .Border(TableBorder.Rounded)
                .BorderColor(Color.Cyan1)
                .AddColumn(new TableColumn("[bold]Key[/]").Centered())
                .AddColumn(new TableColumn("[bold]Selection[/]"))
                .AddColumn(new TableColumn("[bold]Status[/]").Centered());

            for (int i = 0; i < items.Length; i++)
            {
                bool isSelected = selected.Contains(items[i]);
                string status = isSelected ? "[green]Selected[/]" : "[grey]Not selected[/]";
                table.AddRow($"[cyan]{Markup.Escape(keys[i])}[/]", Markup.Escape(items[i]), status);
            }

            AnsiConsole.Write(new Rule($"[bold cyan]{Markup.Escape(title)}[/]").RuleStyle(Color.Cyan1));
            AnsiConsole.Write(table);
            AnsiConsole.MarkupLine("[grey]Press the listed key to toggle; Enter confirms; Esc cancels.[/]");
            ConsoleKeyInfo key = Console.ReadKey(intercept: true);
            if (key.Key == ConsoleKey.Escape)
            {
                AnsiConsole.MarkupLine("[yellow]Cancelled; nothing was saved.[/]");
                return false;
            }
            if (key.Key == ConsoleKey.Enter) return true;
            for (int i = 0; i < keys.Length; i++)
            {
                if (!string.Equals(key.KeyChar.ToString(), keys[i], StringComparison.OrdinalIgnoreCase)) continue;
                if (!selected.Add(items[i])) selected.Remove(items[i]);
                break;
            }
        }
    }

    private static void ShowHeader()
    {
        AnsiConsole.Write(new Rule("[bold cyan]Windows Bootstrap[/]").RuleStyle(Color.Cyan1));
        AnsiConsole.Write(new FigletText("Windows Bootstrap").Color(Color.Cyan1));
        AnsiConsole.Write(new Panel("[bold]ThinkPad T490[/]\n[blue]HAS-003 | Read-only selection prototype[/]\n[grey]No installation, backup, or restore will be performed.[/]")
            .BorderColor(Color.Blue));
    }

    private static void ShowSummary(HashSet<string> groups, HashSet<string> configs, string[] availableConfigs)
    {
        var table = new Table()
            .Border(TableBorder.Rounded)
            .BorderColor(Color.Green)
            .AddColumn(new TableColumn("[bold]Category[/]"))
            .AddColumn(new TableColumn("[bold]Selected values[/]"));

        table.AddRow("[cyan]Application groups[/]", FormatSelection(GroupOrder.Where(groups.Contains)));
        table.AddRow("[cyan]Configuration sets[/]", FormatSelection(availableConfigs.Where(configs.Contains)));
        AnsiConsole.Write(new Panel(table)
            .Header("[bold green]Selection summary[/]")
            .BorderColor(Color.Green));
    }

    private static string FormatSelection(IEnumerable<string> values)
    {
        string[] selected = values.Select(Markup.Escape).ToArray();
        return selected.Length == 0 ? "[yellow]None selected[/]" : string.Join(", ", selected);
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
