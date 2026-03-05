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
using R10.Core.Identity;
using Newtonsoft.Json;
using R10.Core.Entities.Shared;
using System.Net;
using R10.Web.Services;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using OpenIddict.Validation.AspNetCore;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatImageAppController : BaseController, IImageController
    {
        private readonly ICountryApplicationService _applicationService;
        private readonly IDocumentStorage _documentStorageService;
        private readonly IPatImageAppViewModelService _imageViewModelService;
        private readonly IDocumentsViewModelService _docViewModelService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IDocumentService _docService;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public PatImageAppController(
                IPatImageAppViewModelService imageViewModelService,
                IDocumentsViewModelService docViewModelService,
                ICountryApplicationService applicationService,
                IDocumentStorage documentStorageService,
                IDocumentService docService,
                ISystemSettings<PatSetting> settings,
                ICPiUserSettingManager userSettingManager,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _imageViewModelService = imageViewModelService;
            _applicationService = applicationService;
            _settings = settings;
            _docViewModelService = docViewModelService;
            _documentStorageService = documentStorageService;
            _docService = docService;
            _userSettingManager = userSettingManager;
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

        public async Task<IActionResult> ForSignatureRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            if (ModelState.IsValid)
            {
                var images = await _imageViewModelService.CreateViewModelForList(parentId);
                images = images.Where(i => (i.ForSignature.HasValue && (bool)i.ForSignature) || (i.SignedDoc.HasValue && (bool)i.SignedDoc)).ToList();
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

            await _applicationService.GetById(parentId); //this validates the record permission

            var selectedImages = await _imageViewModelService.CreateViewModelForDownload(parentId, selection);
            var compressFile = _documentStorageService.CompressDocuments(selectedImages, SystemType.Patent, User.GetUserName());
            var stream = new MemoryStream(compressFile);
            return new FileStreamResult(stream, "application/zip") { FileDownloadName = "Data.zip" };
        }

        public async Task<IActionResult> GetDefaultImage(string activePage, int appId, bool canUploadImage)
        {
            var image = await _docViewModelService.GetDefaultImage(SystemType.Patent, ScreenCode.Application, SystemTypeCode.Patent, "AppId", appId);
            
            //use invention default
            if (image == null) {
                var invId = (await _applicationService.GetById(appId)).InvId;
                image = await _docViewModelService.GetDefaultImage(SystemType.Patent, ScreenCode.Invention, SystemTypeCode.Patent, "InvId", invId);
            }

            //check default image permission
            var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            if (image != null && !image.IsPublic && userAccountSettings.RestrictPrivateDocuments)
                image = null;

            ViewBag.CanUploadImage = canUploadImage;
            ViewBag.ActivePage = activePage;
            ViewBag.DocumentLink = "P|CA|AppId|" + appId.ToString();
            return ViewComponent("DefaultImage", image);
        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0,string? strId="")
        {
            //var hasPermission = await _applicationService.CountryApplications.AnyAsync(a => a.AppId == imageParent && _docService.DocDocuments.Any(f => f.DocFolder.SystemType == "P" && f.DocFolder.DataKey == "AppId" && f.DocFolder.DataKeyValue == imageParent && f.DocId == id));
            var application = await _applicationService.CountryApplications.FirstOrDefaultAsync(ca => ca.AppId == imageParent);
            if (application ==null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CA-Images-QEmail",
                ParentScreenName = ScreenName.PatImagesApp,
                ParentKey = "AppId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                FileNames = fileNames,
                RoleLink = $"PI,{application.InvId}|PC,{imageParent}",
                ImageParent = imageParent,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                StrId= strId,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                SharePointRecKey = application.CaseNumber + "`" + application.Country + (string.IsNullOrEmpty(application.SubCase) ? "" : "~" + application.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "CA-Images-QEmail", parentScreenName = ScreenName.PatImagesApp, parentKey = "AppId", parentId = id, parentTable = "PC", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, fileNames = fileNames, roleLink = $"PI,{application.InvId}|PC,{imageParent}", imageParent = imageParent, quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailDocResponsbile(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0, string? emailTo = null, string? strId = "")
        {            
            var application = await _applicationService.CountryApplications.FirstOrDefaultAsync(ca => ca.AppId == imageParent);
            if (application == null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CA-Images-QEmail",
                ParentScreenName = ScreenName.PatDocResponsibleAssigned,
                ParentKey = "AppId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                FileNames = fileNames,
                RoleLink = $"PI,{application.InvId}|PC,{imageParent}",
                ImageParent = imageParent,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                EmailTo = emailTo,
                StrId = strId,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                SharePointRecKey = application.CaseNumber + "`" + application.Country + (string.IsNullOrEmpty(application.SubCase) ? "" : "~" + application.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }

        public async Task<IActionResult> EmailReassignedDocResponsbile(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0, string? emailTo = null, string? strId = "")
        {
            var application = await _applicationService.CountryApplications.FirstOrDefaultAsync(ca => ca.AppId == imageParent);
            if (application == null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CA-Images-QEmail",
                ParentScreenName = ScreenName.PatDocResponsibleReassigned,
                ParentKey = "AppId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                FileNames = fileNames,
                RoleLink = $"PI,{application.InvId}|PC,{imageParent}",
                ImageParent = imageParent,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                EmailTo = emailTo,
                StrId = strId,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                SharePointRecKey = application.CaseNumber + "`" + application.Country + (string.IsNullOrEmpty(application.SubCase) ? "" : "~" + application.SubCase)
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
                    docs = await graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, text);
                else
                    docs = await graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, new List<string> { SharePointDocLibraryFolder.Application }, text);

                if (canViewPublicOnly)
                {
                    docs = docs.Where(d => !d.IsPrivate || d.ModifiedBy.ToLower() == User.GetUserName().ToLower()).ToList();
                }
                var names = docs.Select(d => d.DocName).Distinct().OrderBy(d => d).ToList();
                var list = names.Select(s => new DocPickListViewModel { DocName = s }).ToList();
                return Json(list);

            }
            else
            {
                var docs = _docService.DocDocuments.Where(d => d.DocFolder.SystemType == SystemTypeCode.Patent && d.DocFolder.DataKey == "AppId" && _applicationService.CountryApplications.Any(a => a.AppId == d.DocFolder.DataKeyValue));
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