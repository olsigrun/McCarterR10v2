using R10.Web.Helpers;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Newtonsoft.Json.Linq;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Helpers;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Services
{
    public class DMSImageViewModelService : IDMSImageViewModelService
    {
        private readonly ISystemSettings<DMSSetting> _settings;
        private readonly IDocumentService _docService;
        private readonly ClaimsPrincipal _user;

        public DMSImageViewModelService(
            ISystemSettings<DMSSetting> settings,
            IDocumentService docService,
            ClaimsPrincipal user)
        {
            _settings = settings;
            _docService = docService;
            _user = user;
        }

        public async Task<List<DocDocumentListViewModel>> CreateViewModelForList(int parentId)
        {
            var settings = await _settings.GetSetting();
            var docs = await _docService.DocDocuments.Where(d => _docService.DocFolders.Where(f => f.SystemType == SystemTypeCode.DMS && f.DataKey == "DMSId" && f.DataKeyValue == parentId)
                                .Any(f => f.FolderId == d.FolderId))
                                .ProjectTo<DocDocumentListViewModel>()
                                .ToListAsync();

            var canViewPublicOnly = settings.IsRestrictPrivateDocAccessOn && await _docService.IsUserRestrictedFromPrivateDocuments();
            if (canViewPublicOnly)
            {
                docs = docs.Where(d => (d.FolderIsPublic || d.FolderCreatedBy == _user.GetUserName()) && (!d.IsPrivate || d.CreatedBy == _user.GetUserName())).ToList();
            }

            //docs.ForEach(d => {
            //    if (d.ThumbFileName != null && !d.ThumbFileName.StartsWith("logo"))
            //        d.ThumbFileName = ImageHelper.GetThumbnailIcon(d.DocFileName, d.ThumbFileName) ?? "";
            //});
            return docs;

        }

        public async Task<List<DocDocumentListViewModel>> CreateViewModelForDownload(int parentId, string selection)
        {
            var keys = selection.Split(',');
            var selectionList = keys.Select(k => new DocDocumentListViewModel { DocId = Convert.ToInt32(k) });

            var docs = await _docService.DocDocuments.Where(d => _docService.DocFolders.Where(f => f.SystemType == SystemTypeCode.DMS && ((f.DataKey == "DMSId" && f.DataKeyValue == parentId)))
                                .Any(f => f.FolderId == d.FolderId)).Select(d =>
                                  new DocDocumentListViewModel
                                  {
                                      DocId = d.DocId,
                                      UserFileName = d.DocFile.UserFileName,
                                      DocFileName = d.DocFile.DocFileName,
                                      FolderId = d.FolderId,
                                  }
                             ).ToListAsync();
            docs = docs.Where(d => selectionList.Any(s => s.DocId == d.DocId) && !string.IsNullOrEmpty(d.DocFileName)).ToList();
            return docs;
        }

    }
}
