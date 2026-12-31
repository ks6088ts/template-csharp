using System.Diagnostics;

namespace TemplateCsharp.Cli.Tests;

/// <summary>Runs the built executable to cover what in-process tests cannot: streams, version, and exit codes.</summary>
public class ProcessTests
{
    [Fact]
    public async Task Verbose_WritesLogsToStderrOnly()
    {
        var (exitCode, output, error) = await RunAsync("greet", "--verbose");

        Assert.Equal(ExitCodes.Success, exitCode);
        Assert.Equal("Hello, World!", output.Trim());
        Assert.Contains("Greeting World", error, StringComparison.Ordinal);
    }

    [Fact]
    public async Task Version_PrintsTheBuildVersion()
    {
        var (exitCode, output, _) = await RunAsync("--version");

        Assert.Equal(ExitCodes.Success, exitCode);
        Assert.Matches(@"^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?(\+[0-9a-f]+)?$", output.Trim());
    }

    [Fact]
    public async Task UsageError_SetsTheProcessExitCode()
    {
        var (exitCode, _, _) = await RunAsync("unknown");

        Assert.Equal(ExitCodes.UsageError, exitCode);
    }

    private static async Task<(int ExitCode, string Output, string Error)> RunAsync(params string[] args)
    {
        var cancellationToken = TestContext.Current.CancellationToken;
        var assembly = typeof(CliApplication).Assembly.Location;
        var startInfo = new ProcessStartInfo("dotnet", ["exec", assembly, .. args])
        {
            RedirectStandardOutput = true,
            RedirectStandardError = true,
        };
        using var process = Process.Start(startInfo)!;
        var output = process.StandardOutput.ReadToEndAsync(cancellationToken);
        var error = process.StandardError.ReadToEndAsync(cancellationToken);
        await process.WaitForExitAsync(cancellationToken);
        return (process.ExitCode, await output, await error);
    }
}
