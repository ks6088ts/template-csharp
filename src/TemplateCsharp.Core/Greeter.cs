namespace TemplateCsharp.Core;

/// <summary>Creates greetings.</summary>
public static class Greeter
{
    /// <summary>Creates a greeting for the given name.</summary>
    /// <param name="name">The name to greet. Surrounding white space is ignored.</param>
    /// <returns>The greeting without a trailing newline.</returns>
    /// <exception cref="ArgumentException"><paramref name="name"/> is empty or white space.</exception>
    public static string Greet(string name)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(name);
        return $"Hello, {name.Trim()}!";
    }
}
