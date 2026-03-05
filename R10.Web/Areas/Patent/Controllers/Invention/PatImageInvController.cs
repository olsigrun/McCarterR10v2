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
using R10.Core.Entities.Documents;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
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
using R10.Core.Identity;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using DocumentFormat.OpenXml.Vml;
using static iText.Svg.SvgConstants;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatImageInvController : BaseController,IImageController
    {
        private readonly IInventionService _inventionService;
        private readonly IPatImageInvViewModelService _imageViewModelService;
        private readonly IDocumentsViewModelService _docViewModelService;
        protected readonly IDocumentService _docService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly ISharePointService _sharePointService;
        protected readonly IDocumentStorage _documentStorageService;
        private readonly GraphSettings _graphSettings;

        public PatImageInvController(
                IPatImageInvViewModelService imageViewModelService,
                IDocumentService docService,
                IDocumentsViewModelService docViewModelService,
                ISystemSettings<PatSetting> settings,
                IInventionService inventionService,
                ICPiUserSettingManager userSettingManager,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings, 
                IDocumentStorage documentStorageService)
        {
            _imageViewModelService = imageViewModelService;
            _docViewModelService = docViewModelService;
            _docService = docService;
            _settings = settings;
            _inventionService = inventionService;
            _userSettingManager = userSettingManager;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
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

            if (property=="Tag") {
                var tags = images.SelectMany(i => i.Tags).ToList();
                
                if (text != null) {
                    tags = tags.Where(t => t.ToLower().Contains(text.ToLower().Replace("*", ""))).ToList();
                }
                var result = tags.OrderBy(t => t).Select(t => new { Tag = t }).Distinct().ToList();
                return Json(result);
            }
            else {
                images = QueryHelper.BuildCriteria(images, property, text, filterType, requiredRelation);
                var propertyExpression = ExpressionHelper.GetStringPropertyExpression<DocDocumentListViewModel>(property);
                var result = images.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
                return Json(result);
            }
            
        }

        public async Task<IActionResult> GetDefaultImage(string activePage, int invId, bool canUploadImage)
        {
            var image = await _docViewModelService.GetDefaultImage(SystemType.Patent, ScreenCode.Invention, SystemTypeCode.Patent, "InvId", invId);

            //check default image permission
            var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            if (image != null && !image.IsPublic && userAccountSettings.RestrictPrivateDocuments)
                image = null;

            ViewBag.CanUploadImage = canUploadImage;
            ViewBag.ActivePage = activePage;
            ViewBag.DocumentLink = "P|Inv|InvId|" + invId.ToString();

            return ViewComponent("DefaultImage", image);
        }

        [HttpPost]
        public async Task<IActionResult> DownloadImage(int parentId, string selection)
        {
            var invention = await _inventionService.GetByIdAsync(parentId); //this validates the record permission
            if (invention == null)
                throw new NoRecordPermissionException();

            var selectedImages = await _imageViewModelService.CreateViewModelForDownload(parentId, selection);
            var compressFile = _documentStorageService.CompressDocuments(selectedImages, SystemType.Patent, User.GetUserName());
            var stream = new MemoryStream(compressFile);
            return new FileStreamResult(stream, "application/zip") { FileDownloadName = "Data.zip" };
        }

        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var settings = await _settings.GetSetting();
            var canViewPublicOnly = settings.IsRestrictPrivateDocAccessOn && await _docService.IsUserRestrictedFromPrivateDocuments();

            if (settings.IsSharePointIntegrationOn && settings.IsSharePointListRealTime)
            {
                var graphClient = _sharePointService.GetGraphClient();
                var docs = new List<SharePointGraphDocPicklistViewModel>();

                if (settings.IsSharePointIntegrationByMetadataOn)
                    docs = await graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Invention, text);
                else
                    docs = await graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, new List<string> { SharePointDocLibraryFolder.Invention }, text);

                if (canViewPublicOnly)
                {
                    docs = docs.Where(d => !d.IsPrivate || d.ModifiedBy.ToLower() == User.GetUserName().ToLower()).ToList();
                }
                var names = docs.Select(d => d.DocName).Distinct().OrderBy(d => d).ToList();
                var list = names.Select(s => new DocPickListViewModel { DocName = s }).ToList();
                return Json(list);

            }
            else {
                var docs = _docService.DocDocuments.Where(d => d.DocFolder.SystemType == SystemTypeCode.Patent && d.DocFolder.DataKey == "InvId" && _inventionService.QueryableList.Any(i => i.InvId == d.DocFolder.DataKeyValue));
                
                if (canViewPublicOnly)
                {
                    docs = docs.Where(d => (!d.DocFolder.IsPrivate || d.DocFolder.CreatedBy.ToLower() == User.GetUserName().ToLower()) && (!d.IsPrivate || d.CreatedBy.ToLower() == User.GetUserName().ToLower()));
                }

                if (property == "Tag")
                {
                    if (!string.IsNullOrEmpty(text)) {
                        docs = docs.Where(d => d.DocDocumentTags.Any(t => EF.Functions.Like(t.Tag, text)));
                    }
                    var tags = docs.SelectMany(d => d.DocDocumentTags).Select(t => t.Tag).OrderBy(t => t).Select(t => new { Tag = t }).Distinct().ToList();
                    return Json(tags);
                }
                else {
                    docs = QueryHelper.BuildCriteria(docs, property, text, filterType, requiredRelation);
                    var list = await docs.Select<DocPickListViewModel>(new string[] { property }).Distinct().OrderBy(property).ToListAsync();
                    return Json(list);
                }
                
            }
        }

    }
}