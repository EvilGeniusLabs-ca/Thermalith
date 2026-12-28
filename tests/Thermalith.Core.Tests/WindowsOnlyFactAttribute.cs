using Xunit;

namespace Thermalith.Core.Tests;

/// <summary>A fact that runs only on Windows and is skipped, with the reason shown, everywhere else.
/// For snapshot tests whose baseline was made on Windows and which depend on the platform font
/// engine (DirectWrite, FreeType, CoreText rasterize the same text differently). Not decided whether
/// Thermalith should draw text the same on every OS: internal worklist, section J, 2026-12-28.</summary>
public sealed class WindowsOnlyFactAttribute : FactAttribute
{
    public WindowsOnlyFactAttribute()
    {
        if (!OperatingSystem.IsWindows())
            Skip = "Text snapshot baseline is from Windows; text rasterizes differently per OS (worklist J, 2026-12-28).";
    }
}
