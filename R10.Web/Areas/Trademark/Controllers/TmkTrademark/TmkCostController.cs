using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Core.Entities.Trademark;
using R9.Core.Interfaces;
using R9.Web.Security;
using System.Threading.Tasks;


namespace R9.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkCostController : BaseController
    {
        private readonly ITmkTrademarkService _trademarkService;
        private readonly ICostTrackingService<TmkCostTrack> _costTrackingService;

        public TmkCostController(ICostTrackingService<TmkCostTrack> costTrackingService, ITmkTrademarkService trademarkService)
        {
            _trademarkService = trademarkService;
            _costTrackingService = costTrackingService;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_costTrackingService.CostTrackings, request, property, text, filterType, requiredRelation);
        }

        // ------------- below for review in relation to related Patent Cost Tracking logic
        public async Task<IActionResult> CostsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = (await _trademarkService.GetCosts(parentId)).ToDataSourceResult(request);
            return Json(result);
        }


    }
}
