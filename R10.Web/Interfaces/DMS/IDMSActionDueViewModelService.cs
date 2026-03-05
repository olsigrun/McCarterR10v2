using Kendo.Mvc.UI;
using R10.Core.Entities.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IDMSActionDueViewModelService
    {
        Task<DMSActionDueDetailViewModel> CreateViewModelForDetailScreen(int id);

        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSActionDue> actionsDue, List<QueryFilterViewModel> dueDateFilters);
        IQueryable<DMSActionDue> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<DMSActionDue> actionsDue);
        DMSActionDue ConvertViewModelToActionDue(DMSActionDueDetailViewModel viewModel);

        Task<List<DMSActionDueDiscInfoViewModel>> GetDiscInfoList(string caseNumber);
        IQueryable<DMSActionDueDiscInfoViewModel> DiscInfo { get; }
        

    }
}
