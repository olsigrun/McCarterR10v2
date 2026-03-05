using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class AMSAnnuitiesController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IAMSDueViewModelService _amsDueViewModelService;

        public AMSAnnuitiesController(IAMSDueViewModelService amsDueViewModelService)
        {
            _amsDueViewModelService = amsDueViewModelService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId, bool outstandingOnly)
        {
            var result = await _amsDueViewModelService.GetAnnuitiesByAnnId(parentId, outstandingOnly);
            var isSortByAmount = request.Sorts.Any(s => s.Member == "AnnuityCost");

            //AnnuityCost is a computed field
            //exec query first before sorting and paging
            if (isSortByAmount)
                result = (await result.ToListAsync()).AsQueryable();

            return Json(result.ToDataSourceResult(request));
        }
    }
}