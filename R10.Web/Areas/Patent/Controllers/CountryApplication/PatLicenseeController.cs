using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Services.Shared;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatLicenseeController : BaseController
    {
        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;


        public PatLicenseeController(ICountryApplicationService countryApplicationService, IStringLocalizer<SharedResource> localizer,
            IDocumentService docService, IDocumentStorage documentStorage)
        {
            _countryApplicationService = countryApplicationService;
            _localizer = localizer;
            _docService = docService;
            _documentStorage = documentStorage;
        }

        public async Task<IActionResult> LicenseesRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatLicensee>().Where(a => a.AppId == parentId).ToListAsync();
            result.ForEach(a =>
            {
                if (a.FileId > 0)
                {
                    var docFile = _docService.DocFiles.FirstOrDefault(f => f.FileId == a.FileId);
                    if (docFile != null)
                    {
                        a.CurrentDocFile = docFile.UserFileName;
                    }
                }
            });
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> LicenseesUpdate(int parentId, 
            [Bind(Prefix = "updated")]IList<PatLicensee> updated,
            [Bind(Prefix = "new")]IList<PatLicensee> added,
            [Bind(Prefix = "deleted")]IList<PatLicensee> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                
                added.Each(a => a.AppId = parentId);
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Licensee has been saved successfully."].ToString() :
                    _localizer["Licensees have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> LicenseesUpdateRemarksOnly(int parentId,
            [Bind(Prefix = "updated")] IList<PatLicensee> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, new List<PatLicensee>(), new List<PatLicensee>());
                var success = updated.Count() == 1 ?
                    _localizer["Licensee has been saved successfully."].ToString() :
                    _localizer["Licensees have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> LicenseeDelete([Bind(Prefix = "deleted")] PatLicensee deleted)
        {
            if (deleted.LicenseeId >= 0)
            {
                await _countryApplicationService.UpdateChild(deleted.AppId, User.GetUserName(), new List<PatLicensee>(), new List<PatLicensee>(), new List<PatLicensee>() { deleted });
                return Ok(new { success = _localizer["Licensee has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var source = _countryApplicationService.QueryableChildList<PatLicensee>();

            if (requiredRelation == "CountryApplication.AMSMain")
            {
                source = source.Where(l => l.CountryApplication.AMSMain.AnnID != null);
                requiredRelation = "";
            }

            return await GetPicklistData(source, request, property, text, filterType, requiredRelation);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanUploadDocuments)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> LicenseeFileUpload()
        {
            var licenseeId = Convert.ToInt32(Request.Form["ChildId"]);
            var appId = Convert.ToInt32(Request.Form["AppId"]);

            if (licenseeId > 0 && Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                var fileExtension = formFile.FileName.Split(".").Last();
                string fileName = fileId + "." + fileExtension;
                await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(appId));

                var licensee = await _countryApplicationService.QueryableChildList<PatLicensee>().Where(a => a.LicenseeId == licenseeId).FirstOrDefaultAsync();
                if (licensee != null)
                {
                    licensee.FileId = fileId;
                    licensee.DocFilePath = fileName;
                    UpdateEntityStamps(licensee, licensee.LicenseeId);
                    var updated = new List<PatLicensee>() { licensee };
                    await _countryApplicationService.UpdateChild(appId, User.GetUserName(), updated, new List<PatLicensee>(), new List<PatLicensee>());
                }
                return Json(new { fileId, fileName, origFileName });
            }
            return BadRequest();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> LicenseeFileDelete(int childId)
        {
            var licensee = await _countryApplicationService.QueryableChildList<PatLicensee>().Where(a => a.LicenseeId == childId).FirstOrDefaultAsync();
            if (licensee != null)
            {
                string fileName = licensee.DocFilePath;
                var fileId = licensee.FileId;

                licensee.FileId = null;
                licensee.DocFilePath = null;
                UpdateEntityStamps(licensee, licensee.LicenseeId);
                var updated = new List<PatLicensee>() { licensee };
                await _countryApplicationService.UpdateChild(licensee.AppId, User.GetUserName(), updated, new List<PatLicensee>(), new List<PatLicensee>());

                var otherRec = await _countryApplicationService.QueryableChildList<PatLicensee>().Where(a => a.LicenseeId != childId && a.FileId == fileId).FirstOrDefaultAsync();
                if (otherRec == null)
                {
                    await DeleteUploadedDocument(fileName);
                }
            }

            return Ok();
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int appId)
        {
            var systemType = SystemType.Patent;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Licensees);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = ScreenCode.Assignment,
                ParentId = appId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = SystemType.Patent;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Licensees);
            await _documentStorage.DeleteFile(fullPath);
        }
    }
}
