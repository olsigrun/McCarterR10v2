using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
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

namespace R10.Web.Areas.AMS.Services
{
    public class AMSStatusUpdateViewModelService : IAMSStatusUpdateViewModelService
    {
        public IQueryable<AMSStatusChangeLog> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSStatusChangeLog> statusChangeLogs)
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
                            statusChangeLogs = statusChangeLogs.Where(l => countries.Contains(l.AMSMain.Country));
                        else
                            statusChangeLogs = statusChangeLogs.Where(l => !countries.Contains(l.AMSMain.Country));

                        mainSearchFilters.Remove(country);
                    }
                }

                var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIClient");
                if (cpiClient != null)
                {
                    statusChangeLogs = statusChangeLogs.Where(l => EF.Functions.Like(l.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
                    mainSearchFilters.Remove(cpiClient);
                }

                var cpiAttorney = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIAttorney");
                if (cpiAttorney != null)
                {
                    statusChangeLogs = statusChangeLogs.Where(l => EF.Functions.Like(l.AMSDue.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode, cpiAttorney.Value));
                    mainSearchFilters.Remove(cpiAttorney);
                }

                var cpiAgent = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIAgent");
                if (cpiAgent != null)
                {
                    statusChangeLogs = statusChangeLogs.Where(l => EF.Functions.Like(l.AMSDue.AMSMain.CountryApplication.Agent.AgentCode, cpiAgent.Value));
                    mainSearchFilters.Remove(cpiAgent);
                }

                if (mainSearchFilters.Any())
                    statusChangeLogs = QueryHelper.BuildCriteria<AMSStatusChangeLog>(statusChangeLogs, mainSearchFilters);
            }

            return statusChangeLogs;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSStatusChangeLog> statusChangeLogs, GetNewStatus GetNewStatus, MapperConfiguration config)
        {
            var model = statusChangeLogs.ProjectTo<AMSStatusUpdateViewModel>(config, new
            {
                GetNewStatus = GetNewStatus
            });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(l => l.CaseNumber).ThenBy(l => l.Country).ThenBy(l => l.SubCase);

            var ids = await model.Select(l => l.LogID).ToArrayAsync();

            var result = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new CPiDataSourceResult()
            {
                Data = result,
                Total = ids.Length,
                Ids = ids
            };
        }
    }
}
