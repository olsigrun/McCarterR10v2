using Microsoft.Extensions.DependencyInjection;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Core.Services;
using R10.Core.Services.ForeignFiling;
using R10.Web.Areas.ForeignFiling.Services;
using R10.Web.Interfaces;
using R10.Web.Interfaces.ForeignFiling;
using R10.Web.Services;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Extensions
{
    public static class ForeignFilingServiceCollectionExtension
    {
        public static IServiceCollection AddForeignFiling(this IServiceCollection services)
        {
            services.AddScoped<IFFDueService, FFDueService>();
            services.AddScoped<IFFDueCountryService, FFDueCountryService>();
            services.AddScoped<IFFInstrxTypeService, FFInstrxTypeService>();
            services.AddScoped<IViewModelService<FFInstrxType>, ViewModelService<FFInstrxType>>();
            services.AddScoped<IFFReminderViewModelService, FFReminderViewModelService>();
            services.AddScoped<IReminderLogService<PatDueDate, FFRemLogDue>, FFReminderLogService>();
            services.AddScoped<IFFActionCloseService, FFActionCloseService>();
            services.AddScoped<IFFActionCloseViewModelService, FFActionCloseViewModelService>();
            services.AddScoped<IActionCloseLetterService, ActionCloseLetterService>();
            services.AddScoped<IFFActionCloseLogViewModelService, FFActionCloseLogViewModelService>();
            services.AddScoped<IFFGenAppViewModelService, FFGenAppViewModelService>();

            //settings
            services.AddScoped<ISystemSettings<FFSetting>, SystemSettings<FFSetting>>();

            return services;
        }
    }
}
