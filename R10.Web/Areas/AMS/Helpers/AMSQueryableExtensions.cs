using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using static R10.Web.Areas.AMS.Helpers.Delegates;

namespace R10.Web.Areas.AMS.Helpers
{
    public static class AMSQueryableExtensions
    {
        public static MapperConfiguration DefaultAMSMapper() => DefaultAMSMapper(new AMSMapperOptions());
        public static MapperConfiguration DefaultAMSMapper(AMSMapperOptions mapOptions) => new MapperConfiguration(cfg => { cfg.AddProfile(new AutoMapperAMSProfileConfig(mapOptions)); });

        public static MapperConfiguration GetAMSMapperConfig(this ClaimsPrincipal user)
        {
            return GetAMSMapperConfig(user, new AMSMapperOptions());
        }

        public static MapperConfiguration GetAMSMapperConfig(this ClaimsPrincipal user, AMSMapperOptions mapOptions)
        {
            if (user.IsAMSIntegrated())
                return new MapperConfiguration(cfg => { cfg.AddProfile(new AutoMapperAMSWithPatentProfileConfig(mapOptions)); });
            else
                return DefaultAMSMapper(mapOptions);
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSMain> amsMain, 
            AMSSetting amsSettings, 
            MapperConfiguration config,
            bool isProductsOn = false,
            bool isLicenseesOn = false,
            GetAnnuityCost? getAnnuityCost = null)
        {
            return amsMain.ProjectTo<T>(config, new
            {
                clientRefTbl = amsSettings.ClientRefTbl,
                clientRefFld = amsSettings.ClientRefFld,
                isProductsOn = isProductsOn,
                isLicenseesOn = isLicenseesOn,
                GetAnnuityCost = getAnnuityCost //no service fee, no vat
            });
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSDue> amsDue,
            AMSSetting amsSettings,
            GetAnnuityCost getAnnuityCost,
            MapperConfiguration config)
        {
            return amsDue.ProjectTo<T>(amsSettings, getAnnuityCost, amsSettings.HasServiceFee, config);
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSDue> amsDue, 
            AMSSetting amsSettings, 
            GetAnnuityCost getAnnuityCost, 
            bool includeServiceFee,
            MapperConfiguration config)
        {
            return amsDue.ProjectTo<T>(config, new
            {
                clientRefTbl = amsSettings.ClientRefTbl,
                clientRefFld = amsSettings.ClientRefFld,
                hasClientInstructionRemarks = amsSettings.PortfolioHasRemarks,
                hasServiceFee = includeServiceFee,
                hasVAT = amsSettings.HasVAT,
                GetAnnuityCost = getAnnuityCost
            });
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSDue> amsDue, 
            AMSSetting amsSettings, 
            GetAnnuityCost getAnnuityCost, 
            IsInstructable isInstructable, 
            IsInGracePeriod isInGracePeriod,
            IsClientPaymentNeeded isClientPaymentNeeded,
            MapperConfiguration config)
        {
            return amsDue.ProjectTo<T>(config, new
            {
                clientRefTbl = amsSettings.ClientRefTbl,
                clientRefFld = amsSettings.ClientRefFld,
                hasClientInstructionRemarks = amsSettings.PortfolioHasRemarks,
                hasServiceFee = amsSettings.HasServiceFee,
                hasVAT = amsSettings.HasVAT,
                GetAnnuityCost = getAnnuityCost,
                IsInstructable = isInstructable,
                IsInGracePeriod = isInGracePeriod,
                IsClientPaymentNeeded = isClientPaymentNeeded
            });
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSDue> amsDue, 
            AMSSetting amsSettings,
            GetAnnuityCost getAnnuityCost,
            bool includeServiceFee,
            List<int> familyDueIds,
            List<string> decisionMakerClients,
            List<int> decisionMgtConflicts,
            List<string> decisionMakerCpiCodes,
            bool isProductsOn,
            bool isLicenseesOn,
        MapperConfiguration config)
        {
            return amsDue.ProjectTo<T>(config, new
            {
                clientRefTbl = amsSettings.ClientRefTbl,
                clientRefFld = amsSettings.ClientRefFld,
                hasClientInstructionRemarks = amsSettings.PortfolioHasRemarks,
                hasServiceFee = includeServiceFee,
                hasVAT = amsSettings.HasVAT,
                GetAnnuityCost = getAnnuityCost,
                isProductsOn = isProductsOn,
                isLicenseesOn = isLicenseesOn,
                family = familyDueIds,
                decisionMakerCpiCodes = decisionMakerCpiCodes,
                decisionMakerClients = decisionMakerClients,
                decisionMgtConflicts = decisionMgtConflicts,
                rowDelim = amsSettings.ReportExcelRecordDelimiter,
                colDelim = amsSettings.ReportExcelFieldDelimiter
            });
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSProjection> amsProjection, 
            AMSSetting amsSettings, 
            GetAnnuityCost getAnnuityCost, 
            MapperConfiguration config,
            bool? hasService = null,
            bool? hasVAT = null,
            bool? printLicenses = null)
        {

            return amsProjection.ProjectTo<T>(config, new
            {
                clientRefTbl = amsSettings.ClientRefTbl,
                clientRefFld = amsSettings.ClientRefFld,
                hasClientInstructionRemarks = amsSettings.PortfolioHasRemarks,
                hasServiceFee = hasService ?? amsSettings.HasServiceFee,
                hasVAT = hasVAT ?? amsSettings.HasVAT,
                GetAnnuityCost = getAnnuityCost,
                isLicenseesOn = printLicenses
            });
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable<AMSInstrxCPiLogDetail> instrxCPiLogDetail, AMSSetting amsSettings, GetAnnuityCost getAnnuityCost, MapperConfiguration config)
        {
            return instrxCPiLogDetail.ProjectTo<T>(config, new
            {
                hasServiceFee = amsSettings.HasServiceFee,
                hasVAT = amsSettings.HasVAT,
                GetAnnuityCost = getAnnuityCost
            });
        }

        //AMSDue Criteria Helper for commonly used fields.
        //Add more criteria as needed.
        public static IQueryable<AMSDue> AddCriteria(this IQueryable<AMSDue> amsDue, List<QueryFilterViewModel> filters, bool isAMSIntegrated)
        {
            if (isAMSIntegrated)
            {
                var cpiClient = filters.FirstOrDefault(f => f.Property == "AMSMain.CPIClient");
                if (cpiClient != null)
                {
                    amsDue = amsDue.Where(d => EF.Functions.Like(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
                    filters.Remove(cpiClient);
                }

                var cpiAgent = filters.FirstOrDefault(f => f.Property == "AMSMain.CPIAgent");
                if (cpiAgent != null)
                {
                    amsDue = amsDue.Where(d => EF.Functions.Like(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAgent : d.AMSMain.CountryApplication.Agent.AgentCode, cpiAgent.Value));
                    filters.Remove(cpiAgent);
                }

                var cpiAttorney = filters.FirstOrDefault(f => f.Property == "AMSMain.CPIAttorney");
                if (cpiAttorney != null)
                {
                    amsDue = amsDue.Where(d => EF.Functions.Like(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode, cpiAttorney.Value));
                    filters.Remove(cpiAttorney);
                }

                var cpiOwner = filters.FirstOrDefault(f => f.Property == "AMSMain.CPIOwner");
                if (cpiOwner != null)
                {
                    amsDue = amsDue.Where(d => d.AMSMain.CountryApplication == null ?
                                            EF.Functions.Like(d.AMSMain.CPIOwner, cpiOwner.Value) :
                                            d.AMSMain.CountryApplication.Owners.Any(co => EF.Functions.Like(co.Owner.OwnerName, cpiOwner.Value))
                                            );
                    filters.Remove(cpiOwner);
                }
            }

            if (filters.Any())
                amsDue = QueryHelper.BuildCriteria<AMSDue>(amsDue, filters);

            return amsDue;
        }
    }
}
