using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Clearance;
using R10.Core.Interfaces;
using R10.Core.Services;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Helpers;
using R10.Core.Entities.Documents;
using R10.Core.Exceptions;


namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcImageController : BaseController, IImageController
    {
        private readonly ITmcImageViewModelService _imageViewModelService;
        private readonly IDocumentsViewModelService _docViewModelService;
        private readonly ISystemSettings<TmcSetting> _settings;
        protected readonly IDocumentService _docService;
        private readonly ITmcClearanceService _tmcClearanceService;
        protected readonly IDocumentStorage _documentStorageService;

        public TmcImageController(
                ITmcImageViewModelService imageViewModelService,
                IDocumentsViewModelService docViewModelService,
                IDocumentService docService,
                ISystemSettings<TmcSetting> settings,
                ITmcClearanceService tmcClearanceService,
                IDocumentStorage documentStorageService) 
        {
            _imageViewModelService = imageViewModelService;
            _docViewModelService = docViewModelService;
            _settings = settings;
            _docService = docService;
            _tmcClearanceService = tmcClearanceService;
            _documentStorageService = documentStorageService;
        }

        public async Task<IActionResult> ImageRead([DataSourceRequest] DataSourceRequest request, int parentId, List<QueryFilterViewModel> criteria)
        {
            if (ModelState.IsValid)
            {
                var images = await _imageViewModelService.CreateViewModelForList(parentId);
                if (criteria.Count > 0)
                {
                    images = await _docViewModelService.ApplyCriteria(images, criteria);
                    var filteredImages = QueryHelper.BuildCriteria(images.AsQueryable(), criteria);
                    return Json(filteredImages.ToDataSourceResult(request));
                }
                return Json(images.ToDataSourceResult(request));
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> GetImageSearchData(string property, string text, FilterType filterType, string requiredRelation = "", int parentId = 0)
        {
            var images = (await _imageViewModelService.CreateViewModelForList(parentId)).AsQueryable();
            images = QueryHelper.BuildCriteria(images, property, text, filterType, requiredRelation);
            var propertyExpression = ExpressionHelper.GetStringPropertyExpression<DocDocumentListViewModel>(property);
            var result = images.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var docs = _docService.DocDocuments.Where(d => d.DocFolder.SystemType == SystemTypeCode.Clearance && d.DocFolder.DataKey == "TmcId");
            docs = QueryHelper.BuildCriteria(docs, property, text, filterType, requiredRelation);

            var settings = await _settings.GetSetting();
            var canViewPublicOnly = settings.IsRestrictPrivateDocAccessOn && await _docService.IsUserRestrictedFromPrivateDocuments();
            if (canViewPublicOnly)
            {
                docs = docs.Where(d => (!d.DocFolder.IsPrivate || d.DocFolder.CreatedBy == User.GetUserName()) && (!d.IsPrivate || d.CreatedBy == User.GetUserName()));
            }

            var list = await docs.Select<DocDocument>(new string[] { property }).Distinct().OrderBy(property).ToListAsync();
            return Json(list);
        }

        [HttpPost]
        public async Task<IActionResult> DownloadImage(int parentId, string selection)
        {
            var clearance = await _tmcClearanceService.GetByIdAsync(parentId); //this validates the record permission
            if (clearance == null)
                throw new NoRecordPermissionException();

            var selectedImages = await _imageViewModelService.CreateViewModelForDownload(parentId, selection);
            var compressFile = _documentStorageService.CompressDocuments(selectedImages, SystemType.SearchRequest, User.GetUserName());
            var stream = new MemoryStream(compressFile);
            return new FileStreamResult(stream, "application/zip") { FileDownloadName = "Data.zip" };
        }
    }
}