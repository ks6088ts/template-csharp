using Microsoft.Extensions.Logging;

namespace TemplateCsharp.Cli;

internal static class CliLogging
{
    /// <summary>Creates loggers that write to stderr, so stdout carries only command results.</summary>
    /// <param name="verbose">Whether to include debug and information messages.</param>
    /// <returns>A factory that flushes pending messages when disposed.</returns>
    public static ILoggerFactory CreateFactory(bool verbose) =>
        LoggerFactory.Create(builder => builder
            .SetMinimumLevel(verbose ? LogLevel.Debug : LogLevel.Warning)
            .AddSimpleConsole(options => options.SingleLine = true)
            .AddConsole(options => options.LogToStandardErrorThreshold = LogLevel.Trace));
}
