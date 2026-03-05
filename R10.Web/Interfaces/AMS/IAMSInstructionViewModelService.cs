using AutoMapper;
using Kendo.Mvc;
using R10.Core.Entities.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSInstructionViewModelService
    {
        Task<List<T>> CreateViewModel<T>(List<AMSInstructionIdentifier> pageIds, MapperConfiguration config, SortDescriptor sort, bool includeServiceFee);
        Task<List<T>> CreateViewModelForExport<T>(TicklerExportCriteria exportCriteria, MapperConfiguration config);
        Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables, bool isAMSIntegrated);
        Task<IEnumerable<AMSInstructionIdentifier>> GetInstructionIds(IQueryable<AMSDue> instructables, MapperConfiguration config, SortDescriptor sort, bool includeFamily, bool includeServiceFee);
        Task<AMSInstructionTotal> GetTotals(List<int> dueIds, bool? includeServiceFee);
        Task<AMSInstructionTotal> GetFamilyTotals(string familyId, List<int> dueIds, bool? includeServiceFee);
    }
}
