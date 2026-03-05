using Microsoft.Extensions.DependencyInjection;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Core.Services;
using R10.Core.Services.AMS;
using R10.Web.Areas.AMS.Services;
using R10.Web.Interfaces;
using R10.Web.Services;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Extensions
{
    public static class AMSServiceCollectionExtension
    {
        public static IServiceCollection AddAMS(this IServiceCollection services)
        {
            services.AddScoped<IAMSMainService, AMSMainService>();
            services.AddScoped<IAMSMainViewModelService, AMSMainViewModelService>();
            services.AddScoped<IAMSDueService, AMSDueService>();
            services.AddScoped<IAMSDueViewModelService, AMSDueViewModelService>();
            services.AddScoped<IAMSInstructionViewModelService, AMSInstructionViewModelService>();
            services.AddScoped<IAMSInstructionsToCPiViewModelService, AMSInstructionsToCPiViewModelService>();
            services.AddScoped<IAMSInstrxCPiLogViewModelService, AMSInstrxCPiLogViewModelService>();
            services.AddScoped<IAMSReminderViewModelService, AMSReminderViewModelService>();
            services.AddScoped<IAMSPrepayViewModelService, AMSPrepayViewModelService>();
            services.AddScoped<IAMSInstrxTypeService, AMSInstrxTypeService>();
            services.AddScoped<IReminderLogService<AMSDue, AMSRemLogDue>, AMSReminderLogService>();
            services.AddScoped<IViewModelService<AMSInstrxType>, ViewModelService<AMSInstrxType>>();
            services.AddScoped<IAMSFeeService, AMSFeeService>();
            services.AddScoped<IAMSVATRateService, AMSVATRateService>();
            services.AddScoped<IViewModelService<AMSFee>, ViewModelService<AMSFee>>();
            services.AddScoped<IViewModelService<AMSVATRate>, ViewModelService<AMSVATRate>>();
            services.AddScoped<ISendToCPiService, SendToCPiService>();
            services.AddScoped<ISendToCPiLetterService, SendToCPiLetterService>();
            services.AddScoped<IAMSInstrxCPiLogService, AMSInstrxCPiLogService>();
            services.AddScoped<IAMSStatusChangeLogService, AMSStatusChangeLogService>();
            services.AddScoped<IAMSMainQuickEmailService, AMSMainQuickEmailService>();
            services.AddScoped<IAMSStatusUpdateViewModelService, AMSStatusUpdateViewModelService>();
            services.AddScoped<IChildEntityService<AMSMain, AMSProduct>, AMSMainChildService<AMSProduct>>();
            services.AddScoped<IChildEntityService<AMSMain, AMSLicensee>, AMSMainChildService<AMSLicensee>>();

            //API
            services.AddScoped<IAMSInstrxApiService, AMSInstrxApiService>();

            //settings
            services.AddScoped<ISystemSettings<AMSSetting>, SystemSettings<AMSSetting>>();

            return services;
        }
    }
}
