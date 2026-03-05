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
    public interface IDisclosureViewModelService
    {
        IQueryable<Disclosure> AddCriteria(IQueryable<Disclosure> disclosures, List<QueryFilterViewModel> mainSearchFilters);
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<Disclosure> disclosures);
        Task<DisclosureDetailViewModel> CreateViewModelForDetailScreen(int id);
        Task<List<DMSQuestionTabViewModel>> GetQuestionTabList(int dmsId);


        // ------ below for review

        //Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<DisclosureView> disclosures);
        //IQueryable<DisclosureView> AddCriteria(List<QueryFilterViewModel> mainSearchFilters);
        //Disclosure ConvertViewModelToDisclosure(DisclosureDetailViewModel viewModel);

        //Task<bool> IsDefaultInventor(int id, string email);
        //Task<bool> HasInventorInitial(int id);
        //Task<bool> HasReviewer(int id);

    }
}
