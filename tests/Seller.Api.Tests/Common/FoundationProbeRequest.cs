using System.ComponentModel.DataAnnotations;

namespace Seller.Api.Tests.Common;

public sealed record FoundationProbeRequest([Required] string Name);
