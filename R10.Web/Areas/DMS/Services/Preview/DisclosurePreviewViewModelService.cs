using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Services
{
    public class DisclosurePreviewViewModelService : IDisclosurePreviewViewModelService
    {
        public IQueryable<Disclosure> AddCriteria(IQueryable<Disclosure> disclosures, List<QueryFilterViewModel> mainSearchFilters, CPiEntityType userPreviewerType, int userPreviewerId)
        {
            if (mainSearchFilters.Count > 0)
            {                
                var inventor = mainSearchFilters.FirstOrDefault(f => f.Property == "Inventor");
                if (inventor != null)
                {
                    disclosures = disclosures.Where(d => d.Inventors.Any(i => EF.Functions.Like(i.PatInventor.Inventor, inventor.Value)));
                    mainSearchFilters.Remove(inventor);
                }

                if (mainSearchFilters.Any())
                {
                    disclosures = QueryHelper.BuildCriteria<Disclosure>(disclosures, mainSearchFilters);
                }
            }

            return disclosures;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<Disclosure> disclosures, CPiEntityType userPreviewerType, int userPreviewerId, string userId)
        {
            var model = disclosures.ProjectTo<DMSPreviewSearchResultViewModel>(new {
                userPreviewerType = (int)userPreviewerType,
                userPreviewerId = userPreviewerId,
                userId = userId
            });

            if (request.Sorts != null && request.Sorts.Any())
            {
                model = model.ApplySorting(request.Sorts);
            }
            else
                model = model.OrderBy(d => d.DisclosureNumber);

            var ids = await model.Select(d => d.DMSId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }
    }
}
