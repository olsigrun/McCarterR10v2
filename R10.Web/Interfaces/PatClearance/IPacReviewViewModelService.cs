using Kendo.Mvc.UI;
using R10.Core.Entities.PatClearance;
using R10.Core.Identity;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IPacReviewViewModelService
    {
        IQueryable<PacClearance> AddCriteria(IQueryable<PacClearance> clearances, List<QueryFilterViewModel> mainSearchFilters, CPiEntityType userReviewerType, int userReviewerId);
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PacClearance> clearances, CPiEntityType userReviewerType, int userReviewerId);
    }
}
