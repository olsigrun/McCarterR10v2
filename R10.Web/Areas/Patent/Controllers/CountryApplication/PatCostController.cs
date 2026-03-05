using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Core.Entities.Patent;
using R9.Core.Interfaces;
using R9.Core.Interfaces.Patent;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatCostController : BaseController
    {
        private readonly ICountryApplicationService _applicationService;
        private readonly ICostTrackingService<PatCostTrack> _costTrackingService;

        public PatCostController(ICountryApplicationService applicationService, ICostTrackingService<PatCostTrack> costTrackingService)
        {
            _applicationService = applicationService;
            _costTrackingService = costTrackingService;
        }

        public async Task<IActionResult> CostsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = (await _costTrackingService.GetByParentIdAsync(parentId)).ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_costTrackingService.CostTrackings, request, property, text, filterType, requiredRelation);
        }

    }
}
