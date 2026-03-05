using Kendo.Mvc.UI;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IDisclosurePreviewViewModelService
    {
        IQueryable<Disclosure> AddCriteria(IQueryable<Disclosure> disclosures, List<QueryFilterViewModel> mainSearchFilters, CPiEntityType userPreviewerType, int userPreviewerId);
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<Disclosure> disclosures, CPiEntityType userPreviewerType, int userPreviewerId, string userId);
    }
}
