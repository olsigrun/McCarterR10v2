using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Trademark;
using R10.Core.Entities;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkLicenseeController : BaseController
    {
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;

        public TmkLicenseeController(ITmkTrademarkService trademarkService,
                                     IStringLocalizer<SharedResource> localizer,
                                     IDocumentService docService, IDocumentStorage documentStorage)
        {
            _trademarkService = trademarkService;
            _localizer = localizer;
            _docService = docService;
            _documentStorage = documentStorage;
        }

        public async Task<IActionResult> LicenseesRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _trademarkService.QueryableChildList<TmkLicensee>().Where(a => a.TmkId == parentId).ToListAsync();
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

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> LicenseesUpdate(int parentId, 
            [Bind(Prefix = "updated")]IEnumerable<TmkLicensee> updated,
            [Bind(Prefix = "new")]IEnumerable<TmkLicensee> added,
            [Bind(Prefix = "deleted")]IEnumerable<TmkLicensee> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.TmkId = parentId);
                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Licensee has been saved successfully."].ToString() :
                    _localizer["Licensees have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> LicenseesUpdateRemarksOnly(int parentId,
          [Bind(Prefix = "updated")] IList<TmkLicensee> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, new List<TmkLicensee>(), new List<TmkLicensee>());
                var success = updated.Count() == 1 ?
                    _localizer["Licensee has been saved successfully."].ToString() :
                    _localizer["Licensees have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> LicenseeDelete([Bind(Prefix = "deleted")] TmkLicensee deleted)
        {
            if (deleted.LicenseeId >= 0)
            {
                await _trademarkService.UpdateChild(deleted.TmkId, User.GetUserName(), new List<TmkLicensee>(), new List<TmkLicensee>(), new List<TmkLicensee>() { deleted });
                return Ok(new { success = _localizer["Licensee has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<TmkLicensee>(), request, property, text, filterType, requiredRelation);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CanUploadDocuments)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> LicenseeFileUpload()
        {
            var licenseeId = Convert.ToInt32(Request.Form["ChildId"]);
            var tmkId = Convert.ToInt32(Request.Form["TmkId"]);

            if (licenseeId > 0 && Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                var fileExtension = formFile.FileName.Split(".").Last();
                string fileName = fileId + "." + fileExtension;
                await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(tmkId));

                var licensee = await _trademarkService.QueryableChildList<TmkLicensee>().Where(a => a.LicenseeId == licenseeId).FirstOrDefaultAsync();
                if (licensee != null)
                {
                    licensee.FileId = fileId;
                    licensee.DocFilePath = fileName;
                    UpdateEntityStamps(licensee, licensee.LicenseeId);
                    var updated = new List<TmkLicensee>() { licensee };
                    await _trademarkService.UpdateChild(tmkId, User.GetUserName(), updated, new List<TmkLicensee>(), new List<TmkLicensee>());
                }
                return Json(new { fileId, fileName, origFileName });
            }
            return BadRequest();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> LicenseeFileDelete(int childId)
        {
            var licensee = await _trademarkService.QueryableChildList<TmkLicensee>().Where(a => a.LicenseeId == childId).FirstOrDefaultAsync();
            if (licensee != null)
            {
                string fileName = licensee.DocFilePath;
                var fileId = licensee.FileId;

                licensee.FileId = null;
                licensee.DocFilePath = null;
                UpdateEntityStamps(licensee, licensee.LicenseeId);
                var updated = new List<TmkLicensee>() { licensee };
                await _trademarkService.UpdateChild(licensee.TmkId, User.GetUserName(), updated, new List<TmkLicensee>(), new List<TmkLicensee>());

                var otherRec = await _trademarkService.QueryableChildList<TmkLicensee>().Where(a => a.LicenseeId != childId && a.FileId == fileId).FirstOrDefaultAsync();
                if (otherRec == null)
                {
                    await DeleteUploadedDocument(fileName);
                }
            }

            return Ok();
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int tmkId)
        {
            var systemType = SystemType.Trademark;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Licensees);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = ScreenCode.Assignment,
                ParentId = tmkId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = SystemType.Trademark;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Licensees);
            await _documentStorage.DeleteFile(fullPath);
        }

    }
}
