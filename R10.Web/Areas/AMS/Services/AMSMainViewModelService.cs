using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Internal;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSMainViewModelService : IAMSMainViewModelService
    {
        private readonly IAMSMainService _amsMainService;
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly IMapper _mapper;

        public AMSMainViewModelService(IAMSMainService amsMainService, IAMSDueService amsDueService, ISystemSettings<AMSSetting> amsSettings, IMapper mapper)
        {
            _amsMainService = amsMainService;
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _mapper = mapper;
        }

        public async Task<IQueryable<AMSMain>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSMain> amsMain, bool isAMSIntegrated)
        {
            if (mainSearchFilters.Count > 0)
            {
                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            amsMain = amsMain.Where(m => countries.Contains(m.Country));
                        else
                            amsMain = amsMain.Where(m => !countries.Contains(m.Country));

                        mainSearchFilters.Remove(country);
                    }
                }

                var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
                if (countryName != null)
                {
                    amsMain = amsMain.Where(m => EF.Functions.Like(m.PatCountry.CountryName, countryName.Value));
                    mainSearchFilters.Remove(countryName);
                }

                var caseTypeOp = mainSearchFilters.GetFilterOperator("CaseTypeOp");
                var caseType = mainSearchFilters.FirstOrDefault(f => f.Property == "CPICaseType");
                if (caseType != null)
                {
                    caseType.Operator = caseTypeOp;
                    var caseTypes = caseType.GetValueList();

                    if (caseTypes.Count > 0)
                    {
                        if (caseType.Operator == "eq")
                            amsMain = amsMain.Where(m => caseTypes.Contains(m.CPICaseType));
                        else
                            amsMain = amsMain.Where(m => !caseTypes.Contains(m.CPICaseType));

                        mainSearchFilters.Remove(caseType);
                    }
                }

                var cpiStatusOp = mainSearchFilters.GetFilterOperator("CPIStatusOp");
                var cpiStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "CPIStatus");
                if (cpiStatus != null)
                {
                    cpiStatus.Operator = cpiStatusOp;
                    var cpiStatuses = cpiStatus.GetValueList();

                    if (cpiStatuses.Count > 0)
                    {
                        if (cpiStatus.Operator == "eq")
                            amsMain = amsMain.Where(m => cpiStatuses.Contains(m.CPIStatus));
                        else
                            amsMain = amsMain.Where(m => !cpiStatuses.Contains(m.CPIStatus));

                        mainSearchFilters.Remove(cpiStatus);
                    }
                }

                var cpiTaxScheduleOp = mainSearchFilters.GetFilterOperator("CPITaxScheduleOp");
                var cpiTaxSchedule = mainSearchFilters.FirstOrDefault(f => f.Property == "CPITaxSchedule");
                if (cpiTaxSchedule != null)
                {
                    cpiTaxSchedule.Operator = cpiTaxScheduleOp;
                    var cpiTaxSchedules = cpiTaxSchedule.GetValueList();

                    if (cpiTaxSchedules.Count > 0)
                    {
                        if (cpiTaxSchedule.Operator == "eq")
                            amsMain = amsMain.Where(m => cpiTaxSchedules.Contains(m.CPITaxSchedule));
                        else
                            amsMain = amsMain.Where(m => !cpiTaxSchedules.Contains(m.CPITaxSchedule));

                        mainSearchFilters.Remove(cpiTaxSchedule);
                    }
                }

                //integrated ams
                //use patent filters
                if (isAMSIntegrated)
                {
                    var orphanOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "OrphanOnly");
                    if (orphanOnly != null)
                    {
                        amsMain = amsMain.Where(m => m.CountryApplication == null);
                        mainSearchFilters.Remove(orphanOnly);
                    }

                    var cpiTitle = mainSearchFilters.FirstOrDefault(f => f.Property == "CPITitle");
                    if (cpiTitle != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.CPITitle : m.CountryApplication.AppTitle, cpiTitle.Value));
                        mainSearchFilters.Remove(cpiTitle);
                    }

                    var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "CPIClient");
                    if (cpiClient != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.CPIClient : m.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
                        mainSearchFilters.Remove(cpiClient);
                    }

                    var clientName = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientName");
                    if (clientName != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.Client.ClientName : m.CountryApplication.Invention.Client.ClientName, clientName.Value));
                        mainSearchFilters.Remove(clientName);
                    }

                    var cpiAgent = mainSearchFilters.FirstOrDefault(f => f.Property == "CPIAgent");
                    if (cpiAgent != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.CPIAgent : m.CountryApplication.Agent.AgentCode, cpiAgent.Value));
                        mainSearchFilters.Remove(cpiAgent);
                    }

                    var agentName = mainSearchFilters.FirstOrDefault(f => f.Property == "Agent.AgentName");
                    if (agentName != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.Agent.AgentName : m.CountryApplication.Agent.AgentName, agentName.Value));
                        mainSearchFilters.Remove(agentName);
                    }

                    var cpiAttorney = mainSearchFilters.FirstOrDefault(f => f.Property == "CPIAttorney");
                    if (cpiAttorney != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.CPIAttorney : m.CountryApplication.Invention.Attorney1.AttorneyCode, cpiAttorney.Value));
                        mainSearchFilters.Remove(cpiAttorney);
                    }

                    var attorneyName = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyName");
                    if (attorneyName != null)
                    {
                        amsMain = amsMain.Where(m => EF.Functions.Like(m.CountryApplication == null ? m.Attorney.AttorneyName : m.CountryApplication.Invention.Attorney1.AttorneyName, attorneyName.Value));
                        mainSearchFilters.Remove(attorneyName);
                    }

                    var cpiOwner = mainSearchFilters.FirstOrDefault(f => f.Property == "CPIOwner");
                    if (cpiOwner != null)
                    {
                        amsMain = amsMain.Where(m => m.CountryApplication == null ?
                                            EF.Functions.Like(m.CPIOwner, cpiOwner.Value) :
                                            m.CountryApplication.Owners.Any(co => EF.Functions.Like(co.Owner.OwnerName, cpiOwner.Value))
                                            );
                        mainSearchFilters.Remove(cpiOwner);
                    }

                    var cpiInventors = mainSearchFilters.FirstOrDefault(f => f.Property == "CPIInventors");
                    if (cpiInventors != null)
                    {
                        amsMain = amsMain.Where(m => m.CountryApplication == null ?
                                            EF.Functions.Like(m.CPIInventors.Replace("\r\n", ""), cpiInventors.Value) :
                                            m.CountryApplication.Inventors.Any(ci => EF.Functions.Like(ci.InventorAppInventor.Inventor, cpiInventors.Value))
                                            );
                        mainSearchFilters.Remove(cpiInventors);
                    }
                }

                //client ref
                var clientRef = mainSearchFilters.FirstOrDefault(f => f.Property == "ClientRef");
                if (clientRef != null)
                {
                    var amsSettings = await _amsSettings.GetSetting();
                    var clientRefFld = amsSettings.ClientRefFld;
                    var clientRefTbl = amsSettings.ClientRefTbl;

                    if (isAMSIntegrated)
                        amsMain = amsMain.Where(d => EF.Functions.Like(
                            d.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.CountryApplication.Invention.ClientRef : d.CountryApplication.AppClientRef
                            , clientRef.Value));
                    else
                        amsMain = amsMain.Where(d => EF.Functions.Like(
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1
                            , clientRef.Value));

                    mainSearchFilters.Remove(clientRef);
                }

                //With outstanding annuities only
                var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.OutstandingOnly");
                if (outstandingOnly != null)
                {
                    var outstandingAnnuities = await _amsDueService.GetAnnuities(outstandingOnly != null);
                    //amsMain = amsMain.Where(m => outstandingAnnuities.Any(ad => ad.AnnID == m.AnnID));

                    //todo: use filter expression
                    var outstandingAnnIds = await outstandingAnnuities.Select(d => d.AnnID).Distinct().ToListAsync();
                    amsMain = amsMain.Where(m => outstandingAnnIds.Any(annId => annId == m.AnnID));

                    mainSearchFilters.Remove(outstandingOnly);
                }

                //AMSDue filters
                if (mainSearchFilters.Any(f => f.Property.StartsWith("AMSDue.")))
                {
                    var annuityYear = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.AnnuityYear");
                    var annuityDueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.AnnuityDueDateFrom");
                    var annuityDueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.AnnuityDueDateTo");
                    var cpiPaymentDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.CPIPaymentDateFrom");
                    var cpiPaymentDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.CPIPaymentDateTo");
                    var cpiReceiptPostDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.CPIReceiptPostDateFrom");
                    var cpiReceiptPostDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.CPIReceiptPostDateTo");
                    var cpiInvoiceNo = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSDue.CPIInvoiceNo");

                    amsMain = amsMain.Where(m => m.AMSDue.Any(d =>
                                    (annuityYear == null || d.AnnuityYear == annuityYear.Value) &&
                                    (annuityDueDateFrom == null || d.AnnuityDueDate >= DateTime.Parse(annuityDueDateFrom.Value)) &&
                                    (annuityDueDateTo == null || d.AnnuityDueDate <= DateTime.Parse(annuityDueDateTo.Value)) &&
                                    (cpiPaymentDateFrom == null || d.CPIPaymentDate >= DateTime.Parse(cpiPaymentDateFrom.Value)) &&
                                    (cpiPaymentDateTo == null || d.CPIPaymentDate <= DateTime.Parse(cpiPaymentDateTo.Value)) &&
                                    (cpiReceiptPostDateFrom == null || d.CPIReceiptPostDate >= DateTime.Parse(cpiReceiptPostDateFrom.Value)) &&
                                    (cpiReceiptPostDateTo == null || d.CPIReceiptPostDate <= DateTime.Parse(cpiReceiptPostDateTo.Value)) &&
                                    (cpiInvoiceNo == null || d.CPIInvoiceNo == cpiInvoiceNo.Value)
                                    ));

                    mainSearchFilters.Remove(annuityYear);
                    mainSearchFilters.Remove(annuityDueDateFrom);
                    mainSearchFilters.Remove(annuityDueDateTo);
                    mainSearchFilters.Remove(cpiPaymentDateFrom);
                    mainSearchFilters.Remove(cpiPaymentDateTo);
                    mainSearchFilters.Remove(cpiReceiptPostDateFrom);
                    mainSearchFilters.Remove(cpiReceiptPostDateTo);
                    mainSearchFilters.Remove(cpiInvoiceNo);
                }

                //Products
                var productName = mainSearchFilters.FirstOrDefault(f => f.Property == "Product.ProductName");
                if (productName != null)
                {
                    var amsSettings = await _amsSettings.GetSetting();
                    var clientRefFld = amsSettings.ClientRefFld;
                    var clientRefTbl = amsSettings.ClientRefTbl;

                    if (isAMSIntegrated)
                        amsMain = amsMain.Where(m => m.CountryApplication.Products.Any(p => p.Product.ProductName == productName.Value));
                    else
                        amsMain = amsMain.Where(m => m.AMSProducts.Any(p => p.Product.ProductName == productName.Value));

                    mainSearchFilters.Remove(productName);
                }

                //Licensees                
                if (mainSearchFilters.Any(f => f.Property.StartsWith("Licensees.")))
                {
                    var licensor = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.Licensor");
                    var licensee = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.Licensee");
                    var licenseNo = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseNo");
                    var licenseStartFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseStartFrom");
                    var licenseStartTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseStartTo");
                    var licenseExpireFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseExpireFrom");
                    var licenseExpireTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseExpireTo");

                    if (isAMSIntegrated)
                        amsMain = amsMain.Where(m => m.CountryApplication.Licensees.Any(l =>
                                    (licensor == null || l.Licensor == licensor.Value) &&
                                    (licensee == null || l.Licensee == licensee.Value) &&
                                    (licenseNo == null || l.LicenseNo == licenseNo.Value) &&
                                    (licenseStartFrom == null || l.LicenseStart >= DateTime.Parse(licenseStartFrom.Value)) &&
                                    (licenseStartTo == null || l.LicenseStart <= DateTime.Parse(licenseStartTo.Value)) &&
                                    (licenseExpireFrom == null || l.LicenseExpire >= DateTime.Parse(licenseExpireFrom.Value)) &&
                                    (licenseExpireTo == null || l.LicenseExpire <= DateTime.Parse(licenseExpireTo.Value))
                                    ));
                    else
                        amsMain = amsMain.Where(m => m.AMSLicensees.Any(l =>
                                    (licensor == null || l.Licensor == licensor.Value) &&
                                    (licensee == null || l.Licensee == licensee.Value) &&
                                    (licenseNo == null || l.LicenseNo == licenseNo.Value) &&
                                    (licenseStartFrom == null || l.LicenseStart >= DateTime.Parse(licenseStartFrom.Value)) &&
                                    (licenseStartTo == null || l.LicenseStart <= DateTime.Parse(licenseStartTo.Value)) &&
                                    (licenseExpireFrom == null || l.LicenseExpire >= DateTime.Parse(licenseExpireFrom.Value)) &&
                                    (licenseExpireTo == null || l.LicenseExpire <= DateTime.Parse(licenseExpireTo.Value))
                                    ));

                    mainSearchFilters.Remove(licensor);
                    mainSearchFilters.Remove(licensee);
                    mainSearchFilters.Remove(licenseNo);
                    mainSearchFilters.Remove(licenseStartFrom);
                    mainSearchFilters.Remove(licenseStartTo);
                    mainSearchFilters.Remove(licenseExpireFrom);
                    mainSearchFilters.Remove(licenseExpireTo);
                }

                if (mainSearchFilters.Any())
                    amsMain = QueryHelper.BuildCriteria<AMSMain>(amsMain, mainSearchFilters);
            }

            return amsMain;
        }

        //public async Task<AMSMainDetailViewModel> CreateViewModelForDetailScreen(int id, MapperConfiguration config)
        //{
        //    var viewModel = new AMSMainDetailViewModel();

        //    if (id > 0)
        //    {
        //        viewModel = await _amsMainService.QueryableList.ProjectTo<AMSMainDetailViewModel>(await _amsSettings.GetSetting(), config).SingleOrDefaultAsync(m => m.AnnID == id);
        //    }

        //    return viewModel;
        //}

        public async Task<T> CreateViewModel<T>(int id, MapperConfiguration config) where T :new()
        {
            var viewModel = new T();

            if (id > 0)
            {
                var amsSettings = await _amsSettings.GetSetting();
                viewModel = await _amsMainService.QueryableList
                                        .Where(m => m.AnnID == id)
                                        .ProjectTo<T>(await _amsSettings.GetSetting(), config, await _amsMainService.CanAccessProducts(), await _amsMainService.IsLicenseesOn(), _amsDueService.GetAnnuityCost)
                                        .SingleOrDefaultAsync();
            }

            return viewModel;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSMain> amsMain, MapperConfiguration config)
        {
            var model = amsMain.ProjectTo<AMSMainSearchResultViewModel>(await _amsSettings.GetSetting(), config);

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase);

            var ids = await model.Select(d => d.AnnID).ToArrayAsync();

            var result = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new CPiDataSourceResult()
            {
                Data = result, // model.ApplyPaging(request.Page, request.PageSize),
                Total = ids.Length,
                Ids = ids
            };
        }

        public AMSMain ConvertViewModelToAMSMain(AMSMainDetailViewModel viewModel)
        {
            var amsMain =  _mapper.Map<AMSMain>(viewModel);
            return amsMain;
        }
    }
}
