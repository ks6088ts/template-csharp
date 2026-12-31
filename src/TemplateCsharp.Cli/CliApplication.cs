using System.CommandLine;
using System.CommandLine.Parsing;

using TemplateCsharp.Cli.Commands;

namespace TemplateCsharp.Cli;

/// <summary>Builds the command tree and maps outcomes to exit codes.</summary>
internal static class CliApplication
{
    /// <summary>Parses the arguments and runs the selected command.</summary>
    /// <param name="args">The arguments without the program name.</param>
    /// <param name="output">Receives command results only.</param>
    /// <param name="error">Receives error messages.</param>
    /// <param name="cancellationToken">Cancels the running command.</param>
    /// <returns>One of <see cref="ExitCodes"/>.</returns>
    public static async Task<int> RunAsync(
        string[] args,
        TextWriter output,
        TextWriter error,
        CancellationToken cancellationToken = default)
    {
        var parseResult = CreateRootCommand().Parse(args);
        if (parseResult.Errors.Count > 0)
        {
            return await ReportUsageErrorsAsync(parseResult.Errors, error);
        }

        var configuration = new InvocationConfiguration
        {
            Output = output,
            Error = error,
            EnableDefaultExceptionHandler = false,
        };
        try
        {
            return await parseResult.InvokeAsync(configuration, cancellationToken);
        }
        catch (Exception exception)
        {
            await error.WriteLineAsync($"error: {exception.Message}");
            return ExitCodes.RuntimeError;
        }
    }

    private static RootCommand CreateRootCommand()
    {
        var verboseOption = new Option<bool>("--verbose", "-v")
        {
            Description = "Write debug logs to stderr.",
            Recursive = true,
        };
        return new RootCommand("A template for C# command-line applications.")
        {
            verboseOption,
            GreetCommand.Create(verboseOption),
        };
    }

    // System.CommandLine returns 1 for these, which would look like a runtime error.
    private static async Task<int> ReportUsageErrorsAsync(IEnumerable<ParseError> errors, TextWriter error)
    {
        foreach (var parseError in errors)
        {
            await error.WriteLineAsync($"error: {parseError.Message}");
        }

        await error.WriteLineAsync("Run with --help for usage.");
        return ExitCodes.UsageError;
    }
}
