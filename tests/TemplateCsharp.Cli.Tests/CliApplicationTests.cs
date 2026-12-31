namespace TemplateCsharp.Cli.Tests;

public class CliApplicationTests
{
    [Theory]
    [InlineData("Hello, World!", "greet")]
    [InlineData("Hello, C#!", "greet", "--name", "C#")]
    public async Task Greet_WritesOnlyTheGreeting(string expected, params string[] args)
    {
        var (exitCode, output, error) = await RunAsync(args);

        Assert.Equal(ExitCodes.Success, exitCode);
        Assert.Equal(expected + Environment.NewLine, output);
        Assert.Empty(error);
    }

    [Theory]
    [InlineData("greet", "--name", " ")]
    [InlineData("greet", "--unknown")]
    [InlineData("unknown")]
    [InlineData]
    public async Task InvalidArguments_ReturnUsageErrorOnStderr(params string[] args)
    {
        var (exitCode, output, error) = await RunAsync(args);

        Assert.Equal(ExitCodes.UsageError, exitCode);
        Assert.Empty(output);
        Assert.StartsWith("error: ", error, StringComparison.Ordinal);
    }

    [Fact]
    public async Task OutputFailure_ReturnsRuntimeError()
    {
        using var output = new FailingWriter();
        using var error = new StringWriter();

        var exitCode = await CliApplication.RunAsync(
            ["greet"], output, error, TestContext.Current.CancellationToken);

        Assert.Equal(ExitCodes.RuntimeError, exitCode);
        Assert.Equal("error: disk full" + Environment.NewLine, error.ToString());
    }

    private static async Task<(int ExitCode, string Output, string Error)> RunAsync(string[] args)
    {
        using var output = new StringWriter();
        using var error = new StringWriter();
        var exitCode = await CliApplication.RunAsync(args, output, error, TestContext.Current.CancellationToken);
        return (exitCode, output.ToString(), error.ToString());
    }

    private sealed class FailingWriter : StringWriter
    {
        public override Task WriteLineAsync(ReadOnlyMemory<char> buffer, CancellationToken cancellationToken = default) =>
            throw new IOException("disk full");
    }
}
