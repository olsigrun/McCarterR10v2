using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Documents;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using R10.Core.Entities.Shared;
using Newtonsoft.Json;
using Microsoft.Extensions.Options;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using OpenIddict.Validation.AspNetCore;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterImageController : BaseController, IImageController
    {
        private readonly IGMMatterImageViewModelService _imageViewModelService;
        private readonly IGMMatterService _gmMatterService;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly IDocumentsViewModelService _docViewModelService;
        protected readonly IDocumentStorage _documentStorageService;
        protected readonly IDocumentService _docService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public MatterImageController(
                IGMMatterImageViewModelService imageViewModelService,
                IDocumentsViewModelService docViewModelService,
                IDocumentStorage documentStorageService, 
                IGMMatterService gmMatterService,
                IDocumentService docService,
                ISystemSettings<GMSetting> settings,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings) 
        {
            _imageViewModelService = imageViewModelService;
            _gmMatterService = gmMatterService;
            _settings = settings;
            _docViewModelService = docViewModelService;
            _documentStorageService = documentStorageService;
            _docService = docService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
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
            if (property == "Tag")
            {
                var tags = images.SelectMany(i => i.Tags).ToList();

                if (text != null)
                {
                    tags = tags.Where(t => t.ToLower().Contains(text.ToLower().Replace("*", ""))).ToList();
                }
                var result = tags.OrderBy(t => t).Select(t => new { Tag = t }).Distinct().ToList();
                return Json(result);
            }
            else
            {
                images = QueryHelper.BuildCriteria(images, property, text, filterType, requiredRelation);
                var propertyExpression = ExpressionHelper.GetStringPropertyExpression<DocDocumentListViewModel>(property);
                var result = images.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
                return Json(result);
            }
        }

        [HttpPost]
        public async Task<IActionResult> DownloadImage(int parentId, string selection)
        {
            var matter = await _gmMatterService.GetByIdAsync(parentId); //this validates the record permission
            if (matter == null)
                return new RecordDoesNotExistResult();

            var selectedImages = await _imageViewModelService.CreateViewModelForDownload(parentId, selection);
            var compressFile = _documentStorageService.CompressDocuments(selectedImages, SystemType.GeneralMatter, User.GetUserName());
            var stream = new MemoryStream(compressFile);
            return new FileStreamResult(stream, "application/zip") { FileDownloadName = "Data.zip" };
        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0, string? strId = "")
        {
            //var hasPermission = await _gmMatterService.QueryableList.AnyAsync(g => g.MatId == imageParent && _docService.DocDocuments.Any(f => f.DocFolder.SystemType == "G" && f.DocFolder.DataKey == "MatId" && f.DocFolder.DataKeyValue == imageParent && f.DocId == id));
            var matter = await _gmMatterService.GetByIdAsync(imageParent);
            if (matter==null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "GM-Images-QEmail",
                ParentScreenName = ScreenName.GMImages,
                ParentKey = "MatId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                FileNames = fileNames,
                RoleLink = $"GM,{id}",
                ImageParent = imageParent,
                StrId=strId,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.GeneralMatter,
                SharePointRecKey = matter.CaseNumber  + (string.IsNullOrEmpty(matter.SubCase) ? "" : "~" + matter.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.GeneralMatter, screenCode = "GM-Images-QEmail", parentScreenName = ScreenName.GMImages, parentKey = "MatId", parentId = id, parentTable = "GM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, fileNames = fileNames, roleLink = $"GM,{id}", imageParent = imageParent, quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailDocResponsbile(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0, string? emailTo = null, string? strId = "")
        {
            var matter = await _gmMatterService.GetByIdAsync(imageParent);
            if (matter == null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "GM-Images-QEmail",
                ParentScreenName = ScreenName.GmDocResponsibleAssigned,
                ParentKey = "MatId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                FileNames = fileNames,
                RoleLink = $"GM,{id}",
                ImageParent = imageParent,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                EmailTo = emailTo,
                StrId = strId,
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.GeneralMatter,
                SharePointRecKey = matter.CaseNumber + (string.IsNullOrEmpty(matter.SubCase) ? "" : "~" + matter.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }

        public async Task<IActionResult> EmailReassignedDocResponsbile(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0, string? emailTo = null, string? strId = "")
        {
            var matter = await _gmMatterService.GetByIdAsync(imageParent);
            if (matter == null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "GM-Images-QEmail",
                ParentScreenName = ScreenName.GmDocResponsibleReassigned,
                ParentKey = "MatId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                FileNames = fileNames,
                RoleLink = $"GM,{id}",
                ImageParent = imageParent,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                EmailTo = emailTo,
                StrId = strId,
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.GeneralMatter,
                SharePointRecKey = matter.CaseNumber + (string.IsNullOrEmpty(matter.SubCase) ? "" : "~" + matter.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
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
                    docs = await graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, text);
                else
                    docs = await graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, new List<string> { SharePointDocLibraryFolder.GeneralMatter }, text);

                if (canViewPublicOnly)
                {
                    docs = docs.Where(d => !d.IsPrivate || d.ModifiedBy.ToLower() == User.GetUserName().ToLower()).ToList();
                }
                var names = docs.Select(d => d.DocName).Distinct().OrderBy(d => d).ToList();
                var list = names.Select(s => new DocPickListViewModel { DocName = s }).ToList();
                return Json(list);

            }
            else {
                var docs = _docService.DocDocuments.Where(d => d.DocFolder.SystemType == SystemTypeCode.GeneralMatter && d.DocFolder.DataKey == "MatId" && _gmMatterService.QueryableList.Any(i => i.MatId == d.DocFolder.DataKeyValue));
                if (canViewPublicOnly)
                {
                    docs = docs.Where(d => (!d.DocFolder.IsPrivate || d.DocFolder.CreatedBy.ToLower() == User.GetUserName().ToLower()) && (!d.IsPrivate || d.CreatedBy.ToLower() == User.GetUserName().ToLower()));
                }

                if (property == "Tag")
                {
                    if (!string.IsNullOrEmpty(text))
                    {
                        docs = docs.Where(d => d.DocDocumentTags.Any(t => EF.Functions.Like(t.Tag, text)));
                    }
                    var tags = docs.SelectMany(d => d.DocDocumentTags).Select(t => t.Tag).OrderBy(t => t).Select(t => new { Tag = t }).Distinct().ToList();
                    return Json(tags);
                }
                else
                {
                    docs = QueryHelper.BuildCriteria(docs, property, text, filterType, requiredRelation);
                    var list = await docs.Select<DocPickListViewModel>(new string[] { property }).Distinct().OrderBy(property).ToListAsync();
                    return Json(list);
                }
            }
            
        }

    }
}