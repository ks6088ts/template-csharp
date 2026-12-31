namespace TemplateCsharp.Core.Tests;

public class GreeterTests
{
    [Theory]
    [InlineData("World", "Hello, World!")]
    [InlineData("  C#  ", "Hello, C#!")]
    public void Greet_ValidName_ReturnsGreeting(string name, string expected) =>
        Assert.Equal(expected, Greeter.Greet(name));

    [Theory]
    [InlineData("")]
    [InlineData("  ")]
    public void Greet_BlankName_Throws(string name) =>
        Assert.Throws<ArgumentException>(() => Greeter.Greet(name));
}
