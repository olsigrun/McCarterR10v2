using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Text;

namespace R10.Core.DTOs
{
    [Keyless]
    public class AuditKeyDTO
    {
        public string? KeyField { get; set; }
        public string? KeyValue { get; set; }
    }
}
