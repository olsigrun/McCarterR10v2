using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Reflection;
using System.Threading.Tasks;
using DocumentFormat.OpenXml.EMMA;
using DocumentFormat.OpenXml.Office.CustomUI;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Query.SqlExpressions;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.ViewComponents;
using static Microsoft.Extensions.Logging.EventSource.LoggingEventSource;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = IDSAuthorizationPolicy.CanAccessSystem)]
    public class PatIDSManageController : BaseController
    {
        private readonly IPatIDSManageService _idsManageService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IPatIDSService _idsService;
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<IDSResource> _localizer;

        public PatIDSManageController(IPatIDSManageService idsManageService, ICountryApplicationService applicationService,
                                      IPatIDSService idsService, IAuthorizationService authService,
                                      ISystemSettings<PatSetting> settings,
                                      IStringLocalizer<IDSResource> localizer)
        {
            _idsManageService = idsManageService;
            _applicationService = applicationService;
            _idsService = idsService;
            _authService = authService;
            _settings = settings;
            _localizer = localizer;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "idsManageSearch",
                Title = _localizer["IDS Search"].ToString(),
                CanAddRecord = false,
                GridPageSize = 10,
                HasSavedCriteria = true
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public  IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "idsManageSearchResults",
                Title = _localizer["IDS Search Results"].ToString(),
                CanAddRecord = false,
                GridPageSize = 10
            };
            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var applications = AddCriteria(_idsManageService.IDSManageCases, mainSearchFilters);
            var result = await CreateViewModelForGrid(request, applications);
            return Json(result);
        }

        [HttpGet]
        public async Task<IActionResult> GetIDSInfo(int appId)
        {
            var model = await _applicationService.CountryApplications.Where(c => c.AppId == appId)
                .Select(c => new IDSManageOptions { AppId = c.AppId, CaseNumber = c.CaseNumber, Country = c.Country, SubCase = c.SubCase }).FirstOrDefaultAsync();
            model.Permission = new DetailPagePermission();

            model.Permission.AddIDSSecurityPolicies();
            await model.Permission.ApplyDetailPagePermission(User, _authService);
            return ViewComponent("IDSManage", model);
        }

        public async Task<IActionResult> GetKeywordList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_idsManageService.InventionKeywords, request, property, text, filterType);
        }

        public IActionResult UpdateFilDateScreen(int appId, string recordType) {
            var model = new IDSMassUpdateViewModel { AppId = appId, RecordType = recordType };
            return PartialView("_FilingDateEntry", model);
        }

        [ValidateAntiForgeryToken]
        [HttpPost]
        public async Task<IActionResult> UpdateFilDate([FromBody] IDSMassUpdateViewModel model)
        {
            if (ModelState.IsValid)
            {
                var appRecord = await _applicationService.GetById(model.AppId); 
                var isIDSModify = User.HasRespOfficeFilter(SystemType.IDS) ? (await _authService.AuthorizeAsync(User, appRecord.RespOffice, IDSAuthorizationPolicy.FullModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, IDSAuthorizationPolicy.FullModify)).Succeeded;
                if (!isIDSModify) throw new NoRecordPermissionException();

                await _idsManageService.IDSUpdateFilDate(model.AppId, model.FilDateType, model.RecordType, model.FilDate, model.SpecificFilDate);
                return Ok();
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> CopyToFamilyScreen(int appId, string recordType)
        {
            var appRecord = await _applicationService.GetById(appId);
            if (appRecord != null) {
                var settings = await _settings.GetSetting();
                var model = new PatIDSCopyFamilyActionDTO
                {
                    AppId = appId,
                    Country = appRecord.Country,
                    RecordType = recordType,
                    ActionToGenerate = settings.IDSCopyActionToGenerate,
                    BaseDate = DateTime.Now.Date,
                    DueDate = DateTime.Now.Date.AddMonths(1),
                    Indicator = "Due Date"
                };

                await GetFileIDSDetails("File IDS", appRecord.Country, model);
                model.DueDateFormatted = model.DueDate.ToString("dd-MMM-yyyy");
                return PartialView("_CopyToFamily", model);
            }
            throw new NoRecordPermissionException();
        }

        public async Task<IActionResult> GetFileIDSActionDetails(string country, string actionType,DateTime? baseDate)
        {
            var model = new PatIDSCopyFamilyActionDTO
            { 
                Country = country,
                ActionToGenerate = actionType,
                BaseDate = baseDate ?? DateTime.Now.Date
            };
            await GetFileIDSDetails(actionType, country, model);
            model.DueDateFormatted = model.DueDate.ToString("dd-MMM-yyyy");
            return Json(model);
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> CopyToFamily(PatIDSCopyFamilyActionDTO selection)
        {
            //selection.DueDate = selection.BaseDate.AddMonths(1);
            await _idsService.CopyIDSRelatedCasesToFamily(selection, User.GetUserName());
            return Ok(new { success = _localizer["IDS records have been copied successfully"].ToString() });
        }

        protected IQueryable<PatIDSManageDTO> AddCriteria(IQueryable<PatIDSManageDTO> applications, List<QueryFilterViewModel> mainSearchFilters)
        {
            var keyword = mainSearchFilters.FirstOrDefault(f => f.Property == "Keyword");
            if (keyword != null)
            {
                var keywords = keyword.GetValueListForLoop();
                if (keywords.Count > 0)
                {                   
                    var invPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<Invention>("Keywords.Keyword", keywords, false);
                    ParameterExpression parameterExpression = Expression.Parameter(typeof(PatIDSManageDTO));
                    MemberExpression me = Expression.PropertyOrField(parameterExpression, "Invention");
                    var invoke = Expression.Invoke(invPredicate, me);
                    var lambda = Expression.Lambda<Func<PatIDSManageDTO, bool>>(invoke, parameterExpression);
                    applications = applications.Where(lambda);
                }
                //applications = applications.Where(a => a.Invention.Keywords.Any(k => EF.Functions.Like(k.Keyword, keyword.Value)));
                mainSearchFilters.Remove(keyword);
            }

            var inventor = mainSearchFilters.FirstOrDefault(f => f.Property == "AppInventor");
            if (inventor != null)
            {
                var inventors = inventor.GetValueListForLoop();
                if (inventors.Count > 0)
                {
                    var invtPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatInventorApp>("InventorAppInventor.Inventor", inventors, false);
                    ParameterExpression parameterExpression = Expression.Parameter(typeof(PatIDSManageDTO));
                    MemberExpression me = Expression.PropertyOrField(parameterExpression, "PatInventorApp");
                    var invoke = Expression.Invoke(invtPredicate, me);
                    var lambda = Expression.Lambda<Func<PatIDSManageDTO, bool>>(invoke, parameterExpression);
                    applications = applications.Where(lambda);
                }
                mainSearchFilters.Remove(inventor);
            }

            var groupArtUnit = mainSearchFilters.FirstOrDefault(f => f.Property == "GroupArtUnit");
            if (groupArtUnit != null)
            {
                applications = applications.Where(a => _idsService.IDSRelatedCasesInfos.Any(r => r.AppId == a.AppId && EF.Functions.Like(r.GroupArtUnit, groupArtUnit.Value)));
                mainSearchFilters.Remove(groupArtUnit);
            }

            var applicationStatusOp = mainSearchFilters.GetFilterOperator("ApplicationStatusOp");
            var applicationStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "ApplicationStatus");
            if (applicationStatus != null)
            {
                applicationStatus.Operator = applicationStatusOp;
                var statuses = applicationStatus.GetValueList();

                if (statuses.Count > 0)
                {
                    if (applicationStatus.Operator == "eq")
                        applications = applications.Where(m => statuses.Contains(m.ApplicationStatus));
                    else
                        applications = applications.Where(m => !statuses.Contains(m.ApplicationStatus));

                    mainSearchFilters.Remove(applicationStatus);
                }
            }

            if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Attorney.")) != null)
            {
                Expression<Func<PatIDSManageDTO, bool>> idsPredicate = (item) => false;
                Expression<Func<PatIDSManageDTO, bool>> idsDummyPredicate = (item) => false;

                var attorneyCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyCode");
                if (attorneyCode != null)
                {
                    var attorneyCodes = attorneyCode.GetValueListForLoop();
                    if (attorneyCodes.Count > 0)
                    {
                        Expression<Func<PatIDSManageDTO, bool>> attorneyCodePredicate = (item) => false;
                        foreach (var val in attorneyCodes)
                        {
                            attorneyCodePredicate = attorneyCodePredicate.Or(a => EF.Functions.Like(a.Invention.Attorney1.AttorneyCode, val) ||
                                                                                  EF.Functions.Like(a.Invention.Attorney2.AttorneyCode, val) ||
                                                                                  EF.Functions.Like(a.Invention.Attorney3.AttorneyCode, val) ||
                                                                                  EF.Functions.Like(a.Invention.Attorney4.AttorneyCode, val) ||
                                                                                  EF.Functions.Like(a.Invention.Attorney5.AttorneyCode, val));
                        }

                        if (idsPredicate.ToString() == idsDummyPredicate.ToString())
                            idsPredicate = idsPredicate.Or(attorneyCodePredicate);
                        else
                            idsPredicate = idsPredicate.And(attorneyCodePredicate);
                    }
                }

                var attorneyName = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyName");
                if (attorneyName != null)
                {
                    var attorneyNames = attorneyName.GetValueListForLoop();
                    if (attorneyNames.Count > 0)
                    {
                        Expression<Func<PatIDSManageDTO, bool>> attorneyNamePredicate = (item) => false;
                        foreach (var val in attorneyNames)
                        {
                            attorneyNamePredicate = attorneyNamePredicate.Or(a => EF.Functions.Like(a.Invention.Attorney1.AttorneyName, val) ||
                                                                                EF.Functions.Like(a.Invention.Attorney2.AttorneyName, val) ||
                                                                                EF.Functions.Like(a.Invention.Attorney3.AttorneyName, val) ||
                                                                                EF.Functions.Like(a.Invention.Attorney4.AttorneyName, val) ||
                                                                                EF.Functions.Like(a.Invention.Attorney5.AttorneyName, val));
                        }

                        if (idsPredicate.ToString() == idsDummyPredicate.ToString())
                            idsPredicate = idsPredicate.Or(attorneyNamePredicate);
                        else
                            idsPredicate = idsPredicate.And(attorneyNamePredicate);
                    }
                }
                applications = applications.Where(idsPredicate);

                mainSearchFilters.Remove(attorneyCode);
                mainSearchFilters.Remove(attorneyName);
            }

            if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("IDS.RelatedDateFiled")) != null)
            {
                var idsDateFiledFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "IDS.RelatedDateFiled");
                var idsDateFiledTo = mainSearchFilters.FirstOrDefault(f => f.Property == "IDS.RelatedDateFiledTo");

                Expression<Func<PatIDSManageDTO, bool>> dateFiledFilter = a => _idsService.IDSRelatedCases.Any(r =>
                     r.AppId == a.AppId && (idsDateFiledFrom == null || r.RelatedDateFiled >= Convert.ToDateTime(idsDateFiledFrom.Value)) &&
                     (idsDateFiledTo == null || r.RelatedDateFiled <= Convert.ToDateTime(idsDateFiledTo.Value)));

                applications = applications.Where(dateFiledFilter);
                mainSearchFilters.Remove(idsDateFiledFrom);
                mainSearchFilters.Remove(idsDateFiledTo);
            }

            var showFileOption = mainSearchFilters.FirstOrDefault(f => f.Property == "ShowFiledOption");
            if (showFileOption != null)
            {
                bool.TryParse(showFileOption.Value, out var filed);
                applications = applications.Where(a => (filed && _idsService.IDSRelatedCases.Any(r => r.AppId==a.AppId && r.RelatedDateFiled != null)) ||
                                                       (!filed && _idsService.IDSRelatedCases.Any(r => r.AppId == a.AppId && r.RelatedDateFiled == null)));
                mainSearchFilters.Remove(showFileOption);
            }

            var showWithReferencesOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "WithReferencesOnly");
            if (showWithReferencesOnly != null)
            {
                bool.TryParse(showWithReferencesOnly.Value, out var withRefs);
                if (withRefs) {
                    applications = applications.Where(a => (_idsService.IDSRelatedCases.Any(r => r.AppId == a.AppId)));
                }
                mainSearchFilters.Remove(showWithReferencesOnly);
            }

            var showWithNPLOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "WithNPLOnly");
            if (showWithNPLOnly != null)
            {
                bool.TryParse(showWithNPLOnly.Value, out var withNPL);
                if (withNPL)
                {
                    applications = applications.Where(a => (_idsService.IDSNonPatLiteratures.Any(r => r.AppId == a.AppId)));
                }
                mainSearchFilters.Remove(showWithNPLOnly);
            }

            if (mainSearchFilters.Count > 0)
            {
                applications = QueryHelper.BuildCriteria<PatIDSManageDTO>(applications, mainSearchFilters);
            }
            return applications;
        }

        protected async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatIDSManageDTO> applications)
        {
            if (request.Sorts != null && request.Sorts.Any())
                applications = applications.ApplySorting(request.Sorts);
            else
                applications = applications.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await applications.Select(app => app.AppId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await applications.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        protected async Task GetFileIDSDetails(string actionType, string country, PatIDSCopyFamilyActionDTO model)
        {
            var actionTypeRecord = await _applicationService.PatActionTypes.Where(a => a.ActionType == actionType && (a.Country == country || string.IsNullOrEmpty(a.Country))).Include(a => a.ActionParameters).OrderByDescending(a => a.Country).FirstOrDefaultAsync();
            if (actionTypeRecord != null)
            {
                var actionParameter = actionTypeRecord.ActionParameters.OrderBy(p => p.Indicator).FirstOrDefault();
                if (actionParameter != null)
                {
                    var dueDate = model.BaseDate;
                    if (actionParameter.Yr > 0)
                        dueDate = dueDate.AddYears(actionParameter.Yr);
                    if (actionParameter.Mo > 0)
                        dueDate = dueDate.AddMonths(actionParameter.Mo);
                    if (actionParameter.Dy > 0)
                        dueDate = dueDate.AddDays(actionParameter.Dy);

                    model.ActParamId = actionParameter.ActParamId;
                    model.Indicator = actionParameter.Indicator;
                    model.DueDate = dueDate;
                }
            }
        }

    }
}