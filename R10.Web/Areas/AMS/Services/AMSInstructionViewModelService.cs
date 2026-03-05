using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Areas.AMS.Helpers.Delegates;
using System.Security.Claims;
using R10.Core.Helpers;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSInstructionViewModelService : IAMSInstructionViewModelService
    {
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        protected readonly ClaimsPrincipal _user;

        public AMSInstructionViewModelService(
            IAMSDueService amsDueService, 
            ISystemSettings<AMSSetting> amsSettings, 
            ClaimsPrincipal user)
        {
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _user = user;
        }

        public async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables, bool isAMSIntegrated)
        {
            var amsSettings = await _amsSettings.GetSetting();

            //instruction type setup
            //instructables = instructables.Where(i => string.IsNullOrEmpty(i.ClientInstructionType) || i.ClientInstrxType.InUse);

            //exlcude HideToClient instruction types in portfolio review
            //set hidden IncludeHiddenInstructionTypes on Instructions _SearchTabContent
            var includeHiddenInstructionTypesFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeHiddenInstructionTypes");
            var includeHiddenInstructionTypes = includeHiddenInstructionTypesFilter != null;

            if (!includeHiddenInstructionTypes)
                instructables = instructables.Where(i => string.IsNullOrEmpty(i.ClientInstructionType) || !i.ClientInstrxType.HideToClient);
            if (includeHiddenInstructionTypesFilter != null)
                mainSearchFilters.Remove(includeHiddenInstructionTypesFilter);

            //include instructed defaults to false
            var includeInstructedFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeInstructed");
            var includeInstructed = includeInstructedFilter != null;
            var includeCPIInstructed = amsSettings.PortfolioHasCPIInstructed ? true : includeInstructed;

            //get include instructed business logic from amsdue service
            if (!includeInstructed)
                instructables = instructables.Where(await _amsDueService.ExcludeInstructed());
            if (!includeCPIInstructed)
                instructables = instructables.Where(_amsDueService.ExcludeCPIInstructed);
            if (includeInstructedFilter != null)
                mainSearchFilters.Remove(includeInstructedFilter);

            //include inactive defaults to false
            var includeInactiveFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeInactive");
            var includeInactive = includeInactiveFilter != null;

            if (!includeInactive)
                instructables = instructables.Where(i => i.AMSMain.PatApplicationStatus.ActiveSwitch);
            if (includeInactiveFilter != null)
                mainSearchFilters.Remove(includeInactiveFilter);

            //portfolio review uses amsSettings.PortfolioHasNP. if setting is on, set hidden value in view.
            var includeNPFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeNP");
            var includeNP = includeNPFilter != null;

            if (!includeNP)
                instructables = instructables.Where(_amsDueService.ExcludeNP);
            if (includeNPFilter != null)
                mainSearchFilters.Remove(includeNPFilter);

            //sent to cpi
            var sentToCPI = mainSearchFilters.FirstOrDefault(f => f.Property == "SentToCPI");
            if (sentToCPI != null)
            {
                instructables = instructables.Where(d => d.ClientInstructionSentToCPIFlag == bool.Parse(sentToCPI.Value));
                mainSearchFilters.Remove(sentToCPI);
            }

            //client ref
            var clientRef = mainSearchFilters.FirstOrDefault(f => f.Property == "ClientRef");
            if (clientRef != null)
            {
                var clientRefFld = amsSettings.ClientRefFld;
                var clientRefTbl = amsSettings.ClientRefTbl;

                if (isAMSIntegrated)
                    instructables = instructables.Where(i => EF.Functions.Like(
                        i.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? i.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? i.AMSMain.CPIInvClientRef : i.AMSMain.CPIClientRef1 :
                            clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? i.AMSMain.CountryApplication.Invention.ClientRef : i.AMSMain.CountryApplication.AppClientRef
                        , clientRef.Value));
                else
                    instructables = instructables.Where(i => EF.Functions.Like(
                        clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? i.AMSMain.CPIClientRef2 :
                        clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? i.AMSMain.CPIInvClientRef : i.AMSMain.CPIClientRef1
                        , clientRef.Value));

                mainSearchFilters.Remove(clientRef);
            }

            //integrated ams
            //use patent filters
            //if (isAMSIntegrated)
            //{
            //    var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIClient");
            //    if (cpiClient != null)
            //    {
            //        instructables = instructables.Where(i => EF.Functions.Like(i.AMSMain.CountryApplication == null ? i.AMSMain.CPIClient : i.AMSMain.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
            //        mainSearchFilters.Remove(cpiClient);
            //    }
            //}

            var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIClient");
            if (cpiClient != null)
            {
                var clients = cpiClient.GetValueList();

                //multi select client code
                if (clients.Any())
                {
                    if (isAMSIntegrated)
                        instructables = instructables.Where(i => clients.Contains(i.AMSMain.CountryApplication == null ? i.AMSMain.CPIClient : i.AMSMain.CountryApplication.Invention.Client.ClientCode));
                    else
                        instructables = instructables.Where(i => clients.Contains(i.AMSMain.CPIClient));

                    mainSearchFilters.Remove(cpiClient);
                }
                else if (isAMSIntegrated)
                {
                    instructables = instructables.Where(i => EF.Functions.Like(i.AMSMain.CountryApplication == null ? i.AMSMain.CPIClient : i.AMSMain.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
                    mainSearchFilters.Remove(cpiClient);
                }
            }

            var cpiAttorney = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIAttorney");
            if (cpiAttorney != null)
            {
                instructables = instructables.Where(d => EF.Functions.Like(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode, cpiAttorney.Value));
                mainSearchFilters.Remove(cpiAttorney);
            }

            if (mainSearchFilters.Count > 0)
            {
                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            instructables = instructables.Where(i => countries.Contains(i.AMSMain.Country));
                        else
                            instructables = instructables.Where(i => !countries.Contains(i.AMSMain.Country));

                        mainSearchFilters.Remove(country);
                    }
                }

                if (mainSearchFilters.Any())
                    instructables = QueryHelper.BuildCriteria<AMSDue>(instructables, mainSearchFilters);
            }

            return instructables;
        }

        public async Task<List<T>> CreateViewModel<T>(List<AMSInstructionIdentifier> instructionIds, MapperConfiguration config, SortDescriptor sort, bool includeServiceFee)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var dueIds = instructionIds.Select(t => t.DueId).ToList();
            var familyDueIds = instructionIds.Where(t => !t.Instructable).Select(t => t.DueId).ToList();
            var instructableDueIds = instructionIds.Where(t => t.Instructable).Select(t => t.DueId).ToList();

            //dueids with decision management conflicts
            var decisionMgtConflicts = new List<int>();
            if (amsSettings.HasDecisionMgt)
                decisionMgtConflicts = await _amsDueService.GetDecisionConflicts(instructableDueIds);
            else
                decisionMgtConflicts = null;

            //clients where user is a decision maker
            var decisionMakerClients = new List<string>();
            if (await _amsDueService.IsDecisionManagementUser())
                decisionMakerClients = await _amsDueService.GetDecisionMakerClients();
            else
                decisionMakerClients = null;

            //cpi codes where user is a decision maker
            var decisionMakerCpiCodes = new List<string>();
            if (_user.HasRespOfficeFilter(SystemType.AMS))
                decisionMakerCpiCodes = await _amsDueService.GetDecisionMakerCpiCodes();
            else
                decisionMakerCpiCodes = null;

            GetAnnuityCost GetAnnuityCost = _amsDueService.GetAnnuityCost;
            var model = _amsDueService.QueryableList
                                .Where(d => dueIds.Any(dueId => dueId == d.DueID))
                                .ProjectTo<T>(amsSettings, _amsDueService.GetAnnuityCost, includeServiceFee, familyDueIds, 
                                                           decisionMakerClients, decisionMgtConflicts, decisionMakerCpiCodes, 
                                                           await _amsDueService.IsProductsOn(), 
                                                           await _amsDueService.IsLicenseesOn(),
                                                           config);
            return ApplyInstructionSorting((await model.ToListAsync()).AsQueryable(), sort).ToList();
        }

        public async Task<List<T>> CreateViewModelForExport<T>(TicklerExportCriteria exportCriteria, MapperConfiguration config)
        {
            var ids = exportCriteria.Ids.Select(i => new AMSInstructionIdentifier() { DueId = i[0], Instructable = (i[1] == 1) }).ToList();
            return await CreateViewModel<T>(ids, config, exportCriteria.Sort, exportCriteria.IncludeServiceFee);
        }

        public async Task<IEnumerable<AMSInstructionIdentifier>> GetInstructionIds(IQueryable<AMSDue> instructables, MapperConfiguration config, SortDescriptor sort, bool includeFamily, bool includeServiceFee)
        {
            GetAnnuityCost getAnnuityCost = _amsDueService.GetAnnuityCost;
            var amsSettings = await _amsSettings.GetSetting();
            var temp = await instructables.ProjectTo<AMSInstructionSortFieldsViewModel>(config, new 
            { 
                isInstructable = true,
                hasServiceFee = includeServiceFee,
                hasVAT = amsSettings.HasVAT,
                GetAnnuityCost = getAnnuityCost
            }).ToListAsync();

            if (includeFamily)
            {
                var instructableAnnIds = temp.Select(i => i.AnnId).Distinct().ToList();
                var instructableCaseNumbers = temp.Select(i => i.CaseNumber).Distinct().ToList();

                //REMOVE !instructableAnnIds.Any(annId => annId == d.AnnID) TO OPTIMIZE SQL QUERY
                //USE List.RemoveAll TO EXCLUDE instructableAnnIds
                //var familyCases = await _amsDueService.QueryableList
                //                    .Where(d => !instructableAnnIds.Any(annId => annId == d.AnnID) && instructableCaseNumbers.Any(caseNumber => caseNumber == d.AMSMain.CaseNumber))
                //                    .Select(d => new { DueID = d.DueID, AnnID = d.AnnID })
                //                    .ToDictionaryAsync(d => d.DueID, d => d.AnnID);
                var familyCasesList = await _amsDueService.QueryableList
                                    .Where(d => instructableCaseNumbers.Any(caseNumber => caseNumber == d.AMSMain.CaseNumber))
                                    .Select(d => new { DueID = d.DueID, AnnID = d.AnnID })
                                    .ToListAsync();
                familyCasesList.RemoveAll(f => instructableAnnIds.Any(annId => annId == f.AnnID));
                var familyCases = familyCasesList.ToDictionary(d => d.DueID, d => d.AnnID);

                var familyDueIds = familyCases.GroupBy(x => x.Value, (x, y) => y.Max(z => z.Key)).ToList();
                if (familyDueIds.Count > 0)
                {
                    var family = await _amsDueService.QueryableList
                                        .Where(d => familyDueIds.Any(dueId => dueId == d.DueID))
                                        .ProjectTo<AMSInstructionSortFieldsViewModel>(config, new { isInstructable = false,
                                            hasServiceFee = includeServiceFee,
                                            hasVAT = amsSettings.HasVAT,
                                            GetAnnuityCost = getAnnuityCost
                                        })
                                        .ToListAsync();
                    temp.AddRange(family);
                }
            }

            var portfolio = temp.AsQueryable();
            portfolio = ApplyInstructionSorting(portfolio, sort);

            var instructionIds = portfolio.Select(t => new AMSInstructionIdentifier() { DueId = t.DueId, Instructable = t.Instructable });
            return instructionIds;
        }

        public async Task<AMSInstructionTotal> GetTotals(List<int> dueIds, bool? includeServiceFee)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var contactId = await _amsDueService.GetUserEntityId();
            var mapper = AMSQueryableExtensions.DefaultAMSMapper(new AMSMapperOptions(amsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), contactId, _user.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn()));

            var clientIntructionTypes = new string[] { "Y", "A" };
            var costs = new List<AMSInstructionCostViewModel>();

            if (await _amsDueService.IsDecisionManagementUser())
                costs = await _amsDueService.QueryableList
                                .Where(d => dueIds.Any(id => id == d.DueID) && 
                                    (((d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) &&
                                    clientIntructionTypes.Any(i => i == d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == contactId).FirstOrDefault().ClientInstructionType)) ||
                                    (!(d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) &&
                                    clientIntructionTypes.Any(i => i == d.ClientInstructionType))
                                    ))
                                .ProjectTo<AMSInstructionCostViewModel>(amsSettings, _amsDueService.GetAnnuityCost, includeServiceFee ?? amsSettings.HasServiceFee, mapper)
                                .ToListAsync();
            else
                costs = await _amsDueService.QueryableList
                                .Where(d => dueIds.Any(id => id == d.DueID) && clientIntructionTypes.Any(i => i == d.ClientInstructionType))
                                .ProjectTo<AMSInstructionCostViewModel>(amsSettings, _amsDueService.GetAnnuityCost, includeServiceFee ?? amsSettings.HasServiceFee, mapper)
                                .ToListAsync();

            var totals = costs.GroupBy(m => m.GetType())
                                .Select(d => new AMSInstructionTotal()
                                {
                                    TotalAmount = d.Sum(s => s.ClientInstructionType == "Y" ? s.TotalCost : 0),
                                    TotalCostToExpiration = d.Sum(s => s.ClientInstructionType == "Y" ? s.CostToExpiration : 0),
                                    SavingsAmount = d.Sum(s => s.ClientInstructionType == "A" ? s.TotalCost : 0),
                                    SavingsCostToExpiration = d.Sum(s => s.ClientInstructionType == "A" ? s.CostToExpiration : 0),
                                })
                                .FirstOrDefault();

            return totals ?? new AMSInstructionTotal();
        }

        public async Task<AMSInstructionTotal> GetFamilyTotals(string familyId, List<int> dueIds, bool? includeServiceFee)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var contactId = await _amsDueService.GetUserEntityId();
            var mapper = AMSQueryableExtensions.DefaultAMSMapper(new AMSMapperOptions(amsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), contactId, _user.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn()));

            var clientIntructionTypes = new string[] { "Y", "A" };
            var costs = new List<AMSInstructionCostViewModel>();

            if (await _amsDueService.IsDecisionManagementUser()) 
                costs = await _amsDueService.QueryableList
                                .Where(d => d.AMSMain.CaseNumber == familyId && dueIds.Any(id => id == d.DueID) &&
                                    (((d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) &&
                                    clientIntructionTypes.Any(i => i == d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == contactId).FirstOrDefault().ClientInstructionType)) ||
                                    (!(d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) &&
                                    clientIntructionTypes.Any(i => i == d.ClientInstructionType))
                                    ))
                                .ProjectTo<AMSInstructionCostViewModel>(amsSettings, _amsDueService.GetAnnuityCost, includeServiceFee ?? amsSettings.HasServiceFee, mapper)
                                .ToListAsync();
            else
                costs = await _amsDueService.QueryableList
                                .Where(d => d.AMSMain.CaseNumber == familyId && dueIds.Any(id => id == d.DueID) && clientIntructionTypes.Any(i => i == d.ClientInstructionType))
                                .ProjectTo<AMSInstructionCostViewModel>(amsSettings, _amsDueService.GetAnnuityCost, includeServiceFee ?? amsSettings.HasServiceFee, mapper)
                                .ToListAsync();

            var totals = costs.GroupBy(m => m.CaseNumber)
                                .Select(d => new AMSInstructionTotal()
                                {
                                    CaseNumber = d.Key,
                                    TotalAmount = d.Sum(s => s.ClientInstructionType == "Y" ? s.TotalCost : 0),
                                    TotalCostToExpiration = d.Sum(s => s.ClientInstructionType == "Y" ? s.CostToExpiration : 0),
                                    SavingsAmount = d.Sum(s => s.ClientInstructionType == "A" ? s.TotalCost : 0),
                                    SavingsCostToExpiration = d.Sum(s => s.ClientInstructionType == "A" ? s.CostToExpiration : 0),
                                })
                                .FirstOrDefault();

            return totals ?? new AMSInstructionTotal();
        }

        private IQueryable<T> ApplyInstructionSorting<T>(IQueryable<T> data, SortDescriptor sort)
        {
            //R8 sorting limited to ff fields
            //|CaseNumber|CountryName|SubCase|CaseType|AppStatus|AnnuityDueDate|AnnuityNoDue|Client|

            var caseNumber = ExpressionHelper.GetPropertyExpression<T>("CaseNumber");
            var countryName = ExpressionHelper.GetPropertyExpression<T>("CountryName");
            var annuityDueDate = ExpressionHelper.GetPropertyExpression<T>("AnnuityDueDate");
            var client = ExpressionHelper.GetPropertyExpression<T>("CPIClient");
            var totalCost = ExpressionHelper.GetPropertyExpression<T>("TotalCost");
            var costToExpiration = ExpressionHelper.GetPropertyExpression<T>("CostToExpiration");

            switch (sort.Member)
            {
                case "CaseNumber":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(caseNumber).ThenBy(countryName).ThenBy(annuityDueDate);
                    else
                        data = data.OrderByDescending(caseNumber).ThenBy(countryName).ThenBy(annuityDueDate);

                    break;

                case "CountryName":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(countryName).ThenBy(annuityDueDate);
                    else
                        data = data.OrderByDescending(countryName).ThenBy(annuityDueDate);

                    break;

                case "CPIClient":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(client).ThenBy(annuityDueDate);
                    else
                        data = data.OrderByDescending(client).ThenBy(annuityDueDate);

                    break;

                case "TotalCost":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(totalCost).ThenBy(annuityDueDate);
                    else
                        data = data.OrderByDescending(totalCost).ThenBy(annuityDueDate);

                    break;

                case "CostToExpiration":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(costToExpiration).ThenBy(annuityDueDate);
                    else
                        data = data.OrderByDescending(costToExpiration).ThenBy(annuityDueDate);

                    break;

                default:
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(annuityDueDate).ThenBy(caseNumber).ThenBy(countryName);
                    else
                        data = data.OrderByDescending(annuityDueDate).ThenBy(caseNumber).ThenBy(countryName);

                    break;
            }

            return data;
        }
    }
}
