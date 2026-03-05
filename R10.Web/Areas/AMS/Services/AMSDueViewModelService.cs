using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Areas.AMS.Helpers.Delegates;
using R10.Web.Areas.AMS.Helpers;
using R10.Core.Entities.ReportScheduler;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSDueViewModelService : IAMSDueViewModelService
    {
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public AMSDueViewModelService(IAMSDueService amsDueService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
        }
        public IQueryable<AMSDue> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> annuitiesDue)
        {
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
                            annuitiesDue = annuitiesDue.Where(ad => countries.Contains(ad.AMSMain.Country));
                        else
                            annuitiesDue = annuitiesDue.Where(ad => !countries.Contains(ad.AMSMain.Country));

                        mainSearchFilters.Remove(country);
                    }
                }

                var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
                if (countryName != null)
                {
                    annuitiesDue = annuitiesDue.Where(ad => EF.Functions.Like(ad.AMSMain.PatCountry.CountryName, countryName.Value));
                    mainSearchFilters.Remove(countryName);
                }

                var caseTypeOp = mainSearchFilters.GetFilterOperator("CaseTypeOp");
                var caseType = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPICaseType");
                if (caseType != null)
                {
                    caseType.Operator = caseTypeOp;
                    var caseTypes = caseType.GetValueList();

                    if (caseTypes.Count > 0)
                    {
                        if (caseType.Operator == "eq")
                            annuitiesDue = annuitiesDue.Where(ad => caseTypes.Contains(ad.AMSMain.CPICaseType));
                        else
                            annuitiesDue = annuitiesDue.Where(ad => !caseTypes.Contains(ad.AMSMain.CPICaseType));

                        mainSearchFilters.Remove(caseType);
                    }
                }

                var cpiStatusOp = mainSearchFilters.GetFilterOperator("CPIStatusOp");
                var cpiStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIStatus");
                if (cpiStatus != null)
                {
                    cpiStatus.Operator = cpiStatusOp;
                    var cpiStatuses = cpiStatus.GetValueList();

                    if (cpiStatuses.Count > 0)
                    {
                        if (cpiStatus.Operator == "eq")
                            annuitiesDue = annuitiesDue.Where(ad => cpiStatuses.Contains(ad.AMSMain.CPIStatus));
                        else
                            annuitiesDue = annuitiesDue.Where(ad => !cpiStatuses.Contains(ad.AMSMain.CPIStatus));

                        mainSearchFilters.Remove(cpiStatus);
                    }
                }

                var cpiTaxScheduleOp = mainSearchFilters.GetFilterOperator("CPITaxScheduleOp");
                var cpiTaxSchedule = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPITaxSchedule");
                if (cpiTaxSchedule != null)
                {
                    cpiTaxSchedule.Operator = cpiTaxScheduleOp;
                    var cpiTaxSchedules = cpiTaxSchedule.GetValueList();

                    if (cpiTaxSchedules.Count > 0)
                    {
                        if (cpiTaxSchedule.Operator == "eq")
                            annuitiesDue = annuitiesDue.Where(ad => cpiTaxSchedules.Contains(ad.AMSMain.CPITaxSchedule));
                        else
                            annuitiesDue = annuitiesDue.Where(ad => !cpiTaxSchedules.Contains(ad.AMSMain.CPITaxSchedule));

                        mainSearchFilters.Remove(cpiTaxSchedule);
                    }
                }

                if (mainSearchFilters.Any())
                    annuitiesDue = QueryHelper.BuildCriteria<AMSDue>(annuitiesDue, mainSearchFilters);
            }

            return annuitiesDue;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> annuitiesDue)
        {
            var model = annuitiesDue.ProjectTo<AMSDueSearchResultViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, AMSQueryableExtensions.DefaultAMSMapper());
            var isSortByAmount = request.Sorts.Any(s => s.Member == "AnnuityCost");

            //AnnuityCost is a computed field
            //exec query first before sorting and paging
            if (isSortByAmount)
                model = (await model.ToListAsync()).AsQueryable();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase);

            var ids = isSortByAmount ? model.Select(d => d.DueID).ToArray() : await model.Select(d => d.DueID).ToArrayAsync();

            var result = isSortByAmount ? model.ApplyPaging(request.Page, request.PageSize).ToList() : await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new CPiDataSourceResult()
            {
                Data = result, // model.ApplyPaging(request.Page, request.PageSize),
                Total = ids.Length,
                Ids = ids
            };
        }

        //public async Task<AMSDueDetailViewModel> CreateViewModelForDetailScreen(int id, MapperConfiguration config)
        //{
        //    var viewModel = new AMSDueDetailViewModel();

        //    if (id > 0)
        //    {
        //        viewModel = await _amsDueService.QueryableList.ProjectTo<AMSDueDetailViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, config).SingleOrDefaultAsync(d => d.DueID == id);
        //    }

        //    return viewModel;
        //}

        public async Task<T> CreateViewModel<T>(int id, MapperConfiguration config) where T : new()
        {
            var viewModel = new T();

            if (id > 0)
            {
                viewModel = await _amsDueService.QueryableList
                                        .Where(d => d.DueID == id)
                                        .ProjectTo<T>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, config)
                                        .SingleOrDefaultAsync();
            }

            return viewModel;
        }

        public async Task<IQueryable<AMSDueListViewModel>> GetAnnuitiesByAnnId(int annId, bool outstandingOnly)
        {
            var annuities = (await _amsDueService.GetAnnuities(outstandingOnly)).Where(d => d.AMSMain.AnnID == annId);
            return annuities.ProjectTo<AMSDueListViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, AMSQueryableExtensions.DefaultAMSMapper());
        }

        public async Task<IQueryable<AMSDueListViewModel>> GetAnnuitiesByAppId(int appId, bool outstandingOnly)
        {
            var annuities = (await _amsDueService.GetAnnuities(outstandingOnly)).Where(d => d.AMSMain.CountryApplication.AppId == appId);
            return annuities.ProjectTo<AMSDueListViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, AMSQueryableExtensions.DefaultAMSMapper());
        }
    }
}
