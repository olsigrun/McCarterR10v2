using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Web.Areas.Shared.ViewModels;
using R9.Web.Interfaces;
using R9.Web.Security;

namespace R9.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatImageInvController : BaseController
    {
        private readonly IPatImageInvViewModelService _viewModelService;
        //private readonly IPatImageInvRepository _repository;
        private readonly IMapper _mapper;

        public PatImageInvController(IPatImageInvViewModelService viewModelService,
                                    IMapper mapper)
        {
            _viewModelService = viewModelService;
            _mapper = mapper;
        }

        //public async Task<IActionResult> ImageRead([DataSourceRequest] DataSourceRequest request, int invId)        
        //{
        //    var result = (await _viewModelService.GetInventionImages(invId)).ToDataSourceResult(request);
        //    return Json(result);
        //}


        //public IActionResult ShowGridView(ChildViewModel model)
        //{
        //    return PartialView("_ImageGridView", model);
        //}

        //public IActionResult ShowImageView(ChildViewModel model)
        //{
        //    return PartialView("_ImageView", model);
        //}
    }
}