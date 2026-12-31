using System.CommandLine;

using Microsoft.Extensions.Logging;

using TemplateCsharp.Core;

namespace TemplateCsharp.Cli.Commands;

/// <summary>Example command. Replace it with your own.</summary>
internal static partial class GreetCommand
{
    public static Command Create(Option<bool> verboseOption)
    {
        var nameOption = new Option<string>("--name", "-n")
        {
            Description = "Name to greet.",
            DefaultValueFactory = _ => "World",
        };
        nameOption.Validators.Add(result =>
        {
            if (string.IsNullOrWhiteSpace(result.GetValueOrDefault<string>()))
            {
                result.AddError("--name must not be empty.");
            }
        });

        var command = new Command("greet", "Print a greeting.") { nameOption };
        command.SetAction(async (parseResult, cancellationToken) =>
        {
            using var loggerFactory = CliLogging.CreateFactory(parseResult.GetValue(verboseOption));
            var logger = loggerFactory.CreateLogger("greet");
            var name = parseResult.GetRequiredValue(nameOption);
            LogGreeting(logger, name);

            var greeting = Greeter.Greet(name);
            await parseResult.InvocationConfiguration.Output.WriteLineAsync(greeting.AsMemory(), cancellationToken);
            return ExitCodes.Success;
        });
        return command;
    }

    [LoggerMessage(Level = LogLevel.Debug, Message = "Greeting {Name}")]
    private static partial void LogGreeting(ILogger logger, string name);
}
