using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.GeneralMatter.Services
{
    public class GMMatterViewModelService: IGMMatterViewModelService
    {
        private readonly IGMMatterService _gmMatterService;
        private readonly IMapper _mapper;
        private readonly IDocumentService _docService;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        public GMMatterViewModelService(IGMMatterService gmMatterService, IMapper mapper, IDocumentService docService,
            ISystemSettings<GMSetting> settings, ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _gmMatterService = gmMatterService;
            _mapper = mapper;
            _docService = docService;
            _settings = settings;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        public IQueryable<GMMatter> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<GMMatter> gmMatters)
        {
            if (mainSearchFilters.Count > 0)
            {
                var settings = _settings.GetSetting().GetAwaiter().GetResult();

                var matterTypeOp = mainSearchFilters.GetFilterOperator("MatterTypeOp");
                var matterType = mainSearchFilters.FirstOrDefault(f => f.Property == "MatterType");
                if (matterType != null)
                {
                    matterType.Operator = matterTypeOp;
                    var matterTypes = matterType.GetValueList();

                    if (matterTypes.Count > 0)
                    {
                        if (matterType.Operator == "eq")
                            gmMatters = gmMatters.Where(m => matterTypes.Contains(m.MatterType));
                        else
                            gmMatters = gmMatters.Where(m => !matterTypes.Contains(m.MatterType) || string.IsNullOrEmpty(m.MatterType));

                        mainSearchFilters.Remove(matterType);
                    }
                }

                var matterStatusOp = mainSearchFilters.GetFilterOperator("MatterStatusOp");
                var matterStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "MatterStatus");
                if (matterStatus != null)
                {
                    matterStatus.Operator = matterStatusOp;
                    var matterStatuses = matterStatus.GetValueList();

                    if (matterStatuses.Count > 0)
                    {
                        if (matterStatus.Operator == "eq")
                            gmMatters = gmMatters.Where(m => matterStatuses.Contains(m.MatterStatus));
                        else
                            gmMatters = gmMatters.Where(m => !matterStatuses.Contains(m.MatterStatus));

                        mainSearchFilters.Remove(matterStatus);
                    }
                }

                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Countries.Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            gmMatters = gmMatters.Where(m => m.Countries.Any(c => countries.Contains(c.Country)));
                        else
                            gmMatters = gmMatters.Where(m => !m.Countries.Any(c => countries.Contains(c.Country)));

                        mainSearchFilters.Remove(country);
                    }
                }

                var areaCodeOp = mainSearchFilters.GetFilterOperator("AreaCodeOp");
                var areaCode = mainSearchFilters.FirstOrDefault(f => f.Property == "AreaCode");
                if (areaCode != null)
                {
                    areaCode.Operator = areaCodeOp;
                    var areaCodes = areaCode.GetValueList();

                    if (areaCodes.Count > 0)
                    {
                        if (areaCode.Operator == "eq")
                            gmMatters = gmMatters.Where(m => m.Countries.Any(c => c.GMCountry.GMAreaCountries.Any(a => areaCodes.Contains(a.GMArea.Area))));
                        else
                            gmMatters = gmMatters.Where(m => !m.Countries.Any(c => c.GMCountry.GMAreaCountries.Any(a => areaCodes.Contains(a.GMArea.Area))));
                    }
                    else
                    {
                        gmMatters = gmMatters.Where(m => m.Countries.Any(c => c.GMCountry.GMAreaCountries.Any(a => a.GMArea.Area == areaCode.Value)));
                    }

                    mainSearchFilters.Remove(areaCode);
                }

                var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
                if (countryName != null)
                {
                    gmMatters = gmMatters.Where(m => m.Countries.Any(c => EF.Functions.Like(c.GMCountry.CountryName, countryName.Value)));
                    mainSearchFilters.Remove(countryName);
                }

                var attorneyCode = mainSearchFilters.FirstOrDefault(f => f.Property == "AttorneyCode");
                if (attorneyCode != null)
                {
                    gmMatters = gmMatters.Where(m => m.Attorneys.Any(a => EF.Functions.Like(a.Attorney.AttorneyCode, attorneyCode.Value)));
                    mainSearchFilters.Remove(attorneyCode);
                }

                var attorneyName = mainSearchFilters.FirstOrDefault(f => f.Property == "AttorneyName");
                if (attorneyName != null)
                {
                    gmMatters = gmMatters.Where(m => m.Attorneys.Any(a => EF.Functions.Like(a.Attorney.AttorneyName, attorneyName.Value)));
                    mainSearchFilters.Remove(attorneyName);
                }

                var contactPerson = mainSearchFilters.FirstOrDefault(f => f.Property == "ContactPerson");
                if (contactPerson != null)
                {
                    gmMatters = gmMatters.Where(m => m.OtherParties.Any(op => EF.Functions.Like(op.GMOtherParty.ContactPerson, contactPerson.Value)));
                    mainSearchFilters.Remove(contactPerson);
                }

                var otherPartyTypeOp = mainSearchFilters.GetFilterOperator("OtherPartyTypeOp");
                var otherPartyType = mainSearchFilters.FirstOrDefault(f => f.Property == "OtherParties.OtherPartyType");
                if (otherPartyType != null)
                {
                    otherPartyType.Operator = otherPartyTypeOp;
                    var otherPartyTypes = otherPartyType.GetValueList();

                    if (otherPartyTypes.Count > 0)
                    {
                        if (otherPartyType.Operator == "eq")
                            gmMatters = gmMatters.Where(m => m.OtherParties.Any(op => otherPartyTypes.Contains(op.OtherPartyType)));
                        else
                            gmMatters = gmMatters.Where(m => !m.OtherParties.Any(op => otherPartyTypes.Contains(op.OtherPartyType)));

                        mainSearchFilters.Remove(otherPartyType);
                    }
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDate.")) != null)
                {
                    var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.ActionDue");
                    var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.Indicator");
                    var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DueDateFrom");
                    var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DueDateTo");
                    var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DateTakenFrom");
                    var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DateTakenTo");
                    var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.ShowOutstandingActionsOnly");

                    gmMatters = gmMatters.Where(a => a.ActionsDue.Any(ad => ad.DueDates.Any(d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                                                                                                       (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                                                                                                       (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                                                       (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                                                       (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                                                       (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                                                       (outstandingOnly == null || d.DateTaken == null))));
                    mainSearchFilters.Remove(actionDue);
                    mainSearchFilters.Remove(indicator);
                    mainSearchFilters.Remove(dueDateFrom);
                    mainSearchFilters.Remove(dueDateTo);
                    mainSearchFilters.Remove(dateTakenFrom);
                    mainSearchFilters.Remove(dateTakenTo);
                    mainSearchFilters.Remove(outstandingOnly);

                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Product.")) != null)
                {
                    var productName = mainSearchFilters.FirstOrDefault(f => f.Property == "Product.ProductName");
                    gmMatters = gmMatters.Where(t => t.GMProducts.Any(tp => EF.Functions.Like(tp.Product.ProductName, productName.Value)));
                    mainSearchFilters.Remove(productName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Images.")) != null)
                {
                    var docName = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DocName");
                    var tag = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.Tag");
                    var dateCreatedFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DateCreatedFrom");
                    var dateCreatedTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DateCreatedTo");
                    var isVerified = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.IsVerified");

                    if (settings.IsSharePointIntegrationOn && settings.IsSharePointListRealTime)
                    {
                        var graphClient = _sharePointService.GetGraphClient();
                        var docs = new List<SharePointGraphDocPicklistViewModel>();

                        if (settings.IsSharePointIntegrationByMetadataOn)
                            docs = graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, docName != null ? docName.Value : "").GetAwaiter().GetResult();
                        else
                            docs = graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, new List<string> { SharePointDocLibraryFolder.GeneralMatter }, docName != null ? docName.Value : "").GetAwaiter().GetResult();

                        if (dateCreatedFrom != null)
                        {
                            docs = docs.Where(d => d.DateModified >= Convert.ToDateTime(dateCreatedFrom.Value)).ToList();
                        }
                        if (dateCreatedTo != null)
                        {
                            docs = docs.Where(d => d.DateModified <= Convert.ToDateTime(dateCreatedTo.Value)).ToList();
                        }

                        if (docs.Count > 0)
                        {
                            docs.ForEach(d =>
                            {
                                var caseNumber = "";
                                var subCase = "";

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var recKeys = d.RecKey.Split(SharePointSeparator.Field);
                                    caseNumber = recKeys[0];
                                    if (recKeys.Length > 1)
                                    {
                                        subCase = recKeys[1];
                                    }
                                }
                                else {
                                    var folders = d.Folder.Split("/");
                                    var caseNumbers = folders[1].Split(SharePointSeparator.Field);
                                    caseNumber = caseNumbers[0];
                                    subCase = "";
                                    if (caseNumbers.Length > 1)
                                    {
                                        subCase = caseNumbers[1];
                                    }
                                }
                                var matter = _gmMatterService.QueryableList.Where(a => a.CaseNumber == caseNumber && a.SubCase == subCase).FirstOrDefaultAsync().GetAwaiter().GetResult();
                                if (matter != null)
                                    d.ParentId = matter.MatId;
                            });
                            var recKeys = docs.Select(d => d.ParentId).ToList();
                            gmMatters = gmMatters.Where(a => recKeys.Contains(a.MatId));
                        }
                        else
                        {
                            gmMatters = gmMatters.Where(a => false);
                        }

                    }
                    else {
                        var tagsList = "";
                        if (tag != null)
                        {
                            var tags = tag.GetValueListForLoop();
                            if (tags.Count > 1)
                            {
                                foreach (var val in tags)
                                {
                                    tagsList = tagsList + val + "~";
                                }
                            }
                        }

                        gmMatters = gmMatters.Where(a =>
                          _docService.DocDocuments.Any(d =>
                              (d.DocFolder.SystemType == SystemTypeCode.GeneralMatter && d.DocFolder.DataKey == "MatId" && d.DocFolder.DataKeyValue == a.MatId) &&
                              (docName == null || EF.Functions.Like(d.DocName, docName.Value)) &&
                              //(tag == null || d.DocDocumentTags.Any(t => EF.Functions.Like(t.Tag, tag.Value))) &&
                              (tag == null || (string.IsNullOrEmpty(tagsList) && d.DocDocumentTags.Any(t => EF.Functions.Like(t.Tag, tag.Value))) || (!string.IsNullOrEmpty(tagsList) && d.DocDocumentTags.Any(t => EF.Functions.Like(tagsList, '%' + t.Tag + '%')))) &&
                              (isVerified == null || d.IsVerified == Convert.ToBoolean(isVerified.Value)) &&
                              (dateCreatedFrom == null || d.DateCreated >= Convert.ToDateTime(dateCreatedFrom.Value)) &&
                              (dateCreatedTo == null || d.DateCreated <= Convert.ToDateTime(dateCreatedTo.Value))
                          )
                    );
                    }

                    mainSearchFilters.Remove(docName);
                    mainSearchFilters.Remove(tag);
                    mainSearchFilters.Remove(dateCreatedFrom);
                    mainSearchFilters.Remove(dateCreatedTo);
                    mainSearchFilters.Remove(isVerified);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DocVerify.")) != null)
                {
                    var actionType = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.ActionType");
                    var verifiedBy = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedBy");
                    var verifiedDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedDateFrom");
                    var verifiedDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedDateTo");

                    string idType = "";
                    int idValue = 0;
                    if (actionType != null)
                    {
                        var actionTypeArray = actionType.Value.Split("|");
                        idType = actionTypeArray[0].ToString().ToLower();
                        idValue = int.Parse(actionTypeArray[1]);
                    }

                    gmMatters = gmMatters.Where(a => a.ActionsDue.Any(ad => (verifiedBy == null || EF.Functions.Like(ad.VerifiedBy, verifiedBy.Value))
                                                        && (verifiedDateFrom == null || ad.DateVerified >= Convert.ToDateTime(verifiedDateFrom.Value))
                                                        && (verifiedDateTo == null || ad.DateVerified <= Convert.ToDateTime(verifiedDateTo.Value))));

                    if (!string.IsNullOrEmpty(idType) && idValue > 0)
                    {
                        if (settings.IsSharePointIntegrationOn && settings.IsSharePointListRealTime)
                        {
                            var graphClient = _sharePointService.GetGraphClient();
                            var docs = new List<SharePointGraphDocPicklistViewModel>();


                            if (settings.IsSharePointIntegrationByMetadataOn)
                                docs = graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, "").GetAwaiter().GetResult();
                            else
                                docs = graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, new List<string> { SharePointDocLibraryFolder.GeneralMatter }, "").GetAwaiter().GetResult();

                            if (docs.Count > 0)
                            {
                                docs.ForEach(d =>
                                {
                                    var caseNumber = "";
                                    var subCase = "";

                                    if (settings.IsSharePointIntegrationByMetadataOn)
                                    {
                                        var recKeys = d.RecKey.Split(SharePointSeparator.Field);
                                        caseNumber = recKeys[0];
                                        if (recKeys.Length > 1)
                                        {
                                            subCase = recKeys[1];
                                        }
                                    }
                                    else
                                    {
                                        var folders = d.Folder.Split("/");
                                        var caseNumbers = folders[1].Split(SharePointSeparator.Field);
                                        caseNumber = caseNumbers[0];
                                        subCase = "";
                                        if (caseNumbers.Length > 1)
                                        {
                                            subCase = caseNumbers[1];
                                        }
                                    }                                    
                                    var matter = _gmMatterService.QueryableList.Where(a => a.CaseNumber == caseNumber && a.SubCase == subCase).FirstOrDefaultAsync().GetAwaiter().GetResult();
                                    if (matter != null)
                                        d.ParentId = matter.MatId;
                                });
                                var docIds = docs.Where(d => d.ParentId > 0).Select(d => new { DriveItemId = d.Id, MatId = d.ParentId }).ToList();
                                var verifications = _docService.DocVerifications.Where(dv => docIds.Any(d => d.DriveItemId == dv.DocDocument.DocFile.DriveItemId)
                                                                && ((idType == "actid" && dv.ActId == idValue) || (idType == "actiontypeid" && dv.ActionTypeID == idValue))
                                                            )
                                                            .Select(d => d.DocDocument.DocFile.DriveItemId).ToListAsync().GetAwaiter().GetResult();

                                var matIds = docIds.Where(d => verifications.Contains(d.DriveItemId)).Select(d => d.MatId).ToList();

                                gmMatters = gmMatters.Where(a => matIds.Contains(a.MatId));
                            }
                            else
                            {
                                gmMatters = gmMatters.Where(a => false);
                            }
                        }
                        else
                        {
                            gmMatters = gmMatters.Where(a =>
                              _docService.DocDocuments.Any(d =>
                                  (d.DocFolder.SystemType == SystemTypeCode.GeneralMatter && d.DocFolder.DataKey.ToLower() == "matid" && d.DocFolder.DataKeyValue == a.MatId) &&
                                  (d.DocVerifications.Any(dv => ((idType == "actid" && dv.ActId == idValue) || (idType == "actiontypeid" && dv.ActionTypeID == idValue))
                                  ))
                              ));
                        }
                    }

                    mainSearchFilters.Remove(actionType);
                    mainSearchFilters.Remove(verifiedBy);
                    mainSearchFilters.Remove(verifiedDateFrom);
                    mainSearchFilters.Remove(verifiedDateTo);
                }

                if (mainSearchFilters.Any())
                    gmMatters = QueryHelper.BuildCriteria<GMMatter>(gmMatters, mainSearchFilters);
            }

            return gmMatters;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMMatter> gmMatters)
        {
            var model = gmMatters.ProjectTo<GMMatterSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(gm => gm.CaseNumber);

            var ids = await model.Select(gm => gm.MatId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<GMMatterDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new GMMatterDetailViewModel();

            if (id > 0)
                viewModel = await _gmMatterService.QueryableList.ProjectTo<GMMatterDetailViewModel>().SingleOrDefaultAsync(m => m.MatId == id);

            if (viewModel != null)
                viewModel.IsAttorneyRequired = _gmMatterService.IsAttorneyRequired;

            return viewModel;
        }

        public IQueryable<CaseNumberLookupViewModel> GetCaseNumbersList(IQueryable<GMMatter> gmMatters, DataSourceRequest request, string textProperty, string text, FilterType filterType)
        {
            if (request.Filters?.Count > 0)
            {
                text = ((FilterDescriptor)request.Filters[0]).Value as string;
            }

            gmMatters = QueryHelper.BuildCriteria(gmMatters, textProperty, text, filterType);
            var result = gmMatters.Select(gm => new CaseNumberLookupViewModel { CaseNumber = gm.CaseNumber }).Distinct().OrderBy(i => i.CaseNumber);
            return result;
        }

        public async Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<GMMatter> gmMatters, string value)
        {
            var result = await gmMatters.Where(gm => gm.CaseNumber == value)
                .Select(gm => new CaseNumberLookupViewModel { CaseNumber = gm.CaseNumber }).FirstOrDefaultAsync();
            return result;
        }

        public GMMatter ConvertViewModelToMatter(GMMatterDetailViewModel viewModel)
        {
            var matter = _mapper.Map<GMMatter>(viewModel);
            return matter;
        }
    }
}
