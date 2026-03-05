using R10.Core.Entities.AMS;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Shared;
using R10.Core.Interfaces;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Extensions
{
    public static class SystemSettingsExtensions
    {
        public static async Task<string> GetMainCPIClientCode(this ISystemSettings<AMSSetting> settings)
        {
            return await settings.GetValue<string>("CPIClientCode", "1");
        }

        public static async Task<bool> IsMultiClient(this ISystemSettings<AMSSetting> settings)
        {
            return !string.IsNullOrEmpty(await settings.GetValue<string>("CPIClientCode", "2"));
        }
    }
}
