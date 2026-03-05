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
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.Shared;
using Newtonsoft.Json;
using System.Net;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterImageActController : BaseController, IImageController
    {
        private readonly IGMMatterImageActViewModelService _imageViewModelService;
        private readonly IActionDueService<GMActionDue, GMDueDate> _actionDueService;
        private readonly IDocumentsViewModelService _docViewModelService;
        protected readonly IDocumentService _docService;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public MatterImageActController(
                IGMMatterImageActViewModelService imageViewModelService,
                IDocumentsViewModelService docViewModelService,
                IActionDueService<GMActionDue, GMDueDate> actionDueService,
                IDocumentStorage documentStorageService,
                IDocumentService docService) 
        {
            _imageViewModelService = imageViewModelService;
            _actionDueService = actionDueService;
            _docViewModelService = docViewModelService;
            _docService = docService;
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

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string fileNames = null, int imageParent = 0, string? strId = "")
        {
            //var hasPermission = await _actionDueService.QueryableList.AnyAsync(a => a.ActId == imageParent && _docService.DocDocuments.Any(f => f.DocFolder.SystemType == "G" && f.DocFolder.DataKey == "ActId" && f.DocFolder.DataKeyValue == imageParent && f.DocId == id));
            var action = await _actionDueService.QueryableList.Include(a => a.GMMatter).FirstOrDefaultAsync(a => a.ActId == imageParent);
            if (action==null)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "Act-Images-QEmail",
                ParentScreenName = ScreenName.GMImagesAct,
                ParentKey = "ActId",
                ParentId = id,
                ParentTable = "GMAct",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"GM,{action.MatId}|GMAct,{id}",
                FileNames = fileNames,
                ImageParent= imageParent,
                StrId= strId,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = action.CaseNumber + (string.IsNullOrEmpty(action.SubCase) ? "" : "~" + action.SubCase) + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.GeneralMatter, screenCode = "Act-Images-QEmail", parentScreenName = ScreenName.GMImagesAct, parentKey = "ActId", parentId = id, parentTable = "GMAct", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, fileNames = fileNames, roleLink = $"GM,{action.MatId}|GMAct,{id}", imageParent = imageParent, quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

    }
}