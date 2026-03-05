using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(Policy = SharedAuthorizationPolicy.Internal)]
    public class FormExtractController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IFormExtractService _formExtractService;
        private readonly IFormExtractViewModelService _formExtractViewModelService;
        private readonly IFormIFWViewModelService _ifwViewModelService;
        private readonly IRTSService _rtsService;

        private readonly IStringLocalizer<SharedResource> _localizer;

        private readonly string pageId = "formExtract";

        public FormExtractController(IFormExtractService formExtractService, IFormExtractViewModelService formExtractViewModelService, IFormIFWViewModelService ifwViewModelService, IRTSService rtsService, IStringLocalizer<SharedResource> localizer)
        {
            _formExtractService = formExtractService;
            _formExtractViewModelService = formExtractViewModelService;
            _ifwViewModelService = ifwViewModelService;
            _rtsService = rtsService;
            _localizer = localizer;
        }

        #region Index

        [Authorize(Policy = PatentAuthorizationPolicy.Internal)]
        public async Task<IActionResult> Patent()
        {
            return await Index("P");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.Internal)]
        public async Task<IActionResult> Trademark()
        {
            return await Index("T");
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.Internal)]
        public async Task<IActionResult> GenMatter()
        {
            return await Index("G");
        }

        private async Task<IActionResult> Index(string systemType)
        {
            var detailData = TempData["DetailData"] == null ? "" : TempData["DetailData"].ToString();
            
            string sourceCode = "";
            string formType = "";
            string formName = "";
            string docDesc = ""; 

            if (!string.IsNullOrEmpty(detailData))
            {
                var tmpData = detailData.Split("|");
                var tmpLen = tmpData.Length;
                if (tmpLen < 4)
                    return BadRequest();

                systemType = tmpData[0];
                sourceCode = tmpLen > 1 ? tmpData[1] : "";
                formType = tmpLen > 2 ? tmpData[2] : "";
                formName = tmpLen > 3 ? tmpData[3] : "";
                docDesc = tmpLen > 4 ? tmpData[4] : ""; 
            }

            var systemTypes = User.GetSystemTypes();
            var model = new FormExtractPageViewModel()
            {
                FRSystemList = await _formExtractViewModelService.GetSystemList(systemTypes),
                DefaultSystemType = systemType,
                DefaultSourceCode = sourceCode,
                DefaultFormType = formType,
                DefaultFormName = formName,
                DefaultDocDesc = docDesc
            };

            return View("Index", model);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.Internal)]
        public async Task<IActionResult> PLActionMapLink(string data = "")
        {
            if (string.IsNullOrEmpty(data))
                return BadRequest();

            TempData["DetailData"] = data;

            return await Index("");
        }
        #endregion

        #region Views
        public async Task<IActionResult> GetSubSearchView(string systemType, string sourceCode, string data = "")                // don't make async to avoid concurrency issues
        {
            var view = await _formExtractViewModelService.GetSubSearchViewAsync(systemType, sourceCode);
            if (string.IsNullOrEmpty(view) || view == "_EmptyView")
            {
                return PartialView("_EmptyView", _localizer["Sorry, the search form for this screen is missing."]);
            }
            ViewBag.PageId = pageId;                                // used by FilterOperatorList component combo

            return PartialView(view, data);                         // data = params passed from linking screens with default values |-delimited
        }

        public async Task<IActionResult> GetMainView(string systemType, string sourceCode)                // don't make async to avoid concurrency issues
        {
            var view = await _formExtractViewModelService.GetMainViewAsync(systemType, sourceCode);
            if (string.IsNullOrEmpty(view) || view == "_EmptyView")
            {
                return PartialView("_EmptyView", _localizer["Sorry, the main form for this screen is missing."]);
            }

            return PartialView(view);
        }

        

        #endregion


        public async Task<IActionResult> GetSourcePicklistData(string systemType)
        {
            var result = await _formExtractViewModelService.GetSourceList(systemType);
            return Json(result);
        }

     
    }
}
