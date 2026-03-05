using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Core.Identity;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Core.Helpers;
using R10.Core;
using R10.Core.Exceptions;
using AutoMapper.QueryableExtensions;
using R10.Core.Entities.Shared;
using R10.Web.Services;
using Kendo.Mvc;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(Policy = SharedAuthorizationPolicy.CanAccessSystem)]
    public class ClientController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IClientViewModelService _clientViewModelService;
        private readonly IClientService _clientService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ICountryLookupViewModelService _countryLookupService;
        private readonly ISystemSettings<DefaultSetting> _settings;
        private readonly IAttorneyService _attorneyService;
        private readonly IOwnerService _ownerService;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "clientDetailsView";

        public ClientController(
            IAuthorizationService authService, IClientViewModelService clientViewModelService,
            IClientService clientService,
            ICountryLookupViewModelService countryLookupService,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<DefaultSetting> settings,
            IAttorneyService attorneyService,
            IOwnerService ownerService,
            IReportService reportService
            )
        {
            _authService = authService;
            _clientViewModelService = clientViewModelService;
            _clientService = clientService;
            _countryLookupService = countryLookupService;
            _localizer = localizer;
            _settings = settings;
            _attorneyService = attorneyService;
            _ownerService = ownerService;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var clientLabel = (await _settings.GetSetting()).LabelClient;

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "clientSearch",
                Title = _localizer[$"{clientLabel} Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                ViewBag.SysCustomFieldSettings = await _clientService.GetCustomFields();
            }

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var clientLabel = (await _settings.GetSetting()).LabelClient;

            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "clientSearchResults",
                Title = _localizer[$"{clientLabel} Search Results"].ToString(),
                CanAddRecord = await CanAddRecord()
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
            if (ModelState.IsValid)
            {
                var clients = _clientViewModelService.AddCriteria(this.Clients, mainSearchFilters);
                var result = await _clientViewModelService.CreateViewModelForGrid(request, clients);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int? id, string code)
        {
            if (id == null && !string.IsNullOrEmpty(code))
                id = await Clients.Where(c => c.ClientCode == code).Select(c => c.ClientID).FirstOrDefaultAsync();

            if (id > 0)
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = false });
            else if ((await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, code = code });
            else
                return new RecordDoesNotExistResult();
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(this.Clients, id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var clientLabel = (await _settings.GetSetting()).LabelClient;
            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer[$"{clientLabel} Detail"].ToString(),
                RecordId = detail.ClientID,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet]
        public async Task<IActionResult> Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = _localizer[(await _settings.GetSetting()).LabelClient].ToString() + " Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] ClientPrintViewModel clientPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(clientPrintModel, ReportType.SharedClientPrintScreen).Result;
            }
            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string code = "")
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            //do not allow add if user entity filter type is client
            //user won't be able to access new record
            Guard.Against.UnAuthorizedAccess(await CanAddRecord());

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");
            else if (!string.IsNullOrEmpty(code))
                page.Detail.ClientCode = code;

            var clientLabel = (await _settings.GetSetting()).LabelClient;
            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer[$"New {clientLabel}"].ToString(),
                RecordId = detail.ClientID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        //standardize method signature to simplify ajax call
        [HttpPost, Authorize(Policy = SharedAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var client = await _clientService.GetByIdAsync(id); //we need the clientcode as alternate key
            client.tStamp = Convert.FromBase64String(tStamp);
            await _clientService.Delete(client);
            return Ok();
        }

        [HttpPost, Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] Client client)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(client, client.ClientID);

                if (client.ClientID > 0)
                    await _clientService.Update(client);
                else
                    await _clientService.Add(client);

                return Json(client.ClientID);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = SharedAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] Client client)
        {
            UpdateEntityStamps(client, client.ClientID);
            await _clientService.UpdateRemarks(client);
            return Json(client.ClientID);
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        public IActionResult SyncToOwnerPrompt()
        {
            if (!Request.IsAjax())
                return RedirectToAction(nameof(Search));
            ViewBag.Url = Request.Path;
            return PartialView("_EntityDataSync", 3);
        }

        public async Task<IActionResult> ClientWithOwnerSyncRead([DataSourceRequest] DataSourceRequest request, string searchText)
        {
            if (ModelState.IsValid)
            {
                var owners = _ownerService.QueryableList.Where(o => this.Clients.Any(c => o.OwnerCode == c.ClientCode) && (string.IsNullOrEmpty(searchText) || o.OwnerCode.Contains(searchText) || o.OwnerName.Contains(searchText)));
                var model = owners.ProjectTo<OwnerSearchResultViewModel>();
                var result = await model.ToDataSourceResultAsync(request);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> AddClientToOwnerRead([DataSourceRequest] DataSourceRequest request)
        {
            if (ModelState.IsValid)
            {
                var clients = this.Clients.Where(c => !_ownerService.QueryableList.Any(o => o.OwnerCode == c.ClientCode));
                var result = await _clientViewModelService.CreateViewModelForGrid(request, clients);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }
        
        public async Task<IActionResult> AddClientToOwner(int id) {
            Guard.Against.UnAuthorizedAccess(User.GetEntityFilterType() != CPiEntityType.Owner);
            await _clientService.AddClientToOwner(new int[] { id });
            return Ok();
        }

        public async Task<IActionResult> SyncClientWithOwner(int[] ids)
        {
            Guard.Against.UnAuthorizedAccess(User.GetEntityFilterType() != CPiEntityType.Owner);
            if (ids.Length > 0)
            {
                await _clientService.SyncClientWithOwner(ids);
            }
            return Ok();
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var client = await _clientService.GetByIdAsync(id);
            if (client == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = client.CreatedBy, dateCreated = client.DateCreated, updatedBy = client.UpdatedBy, lastUpdate = client.LastUpdate, tStamp = client.tStamp });
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ValueMapper(string value)
        {
            var client = await this.Clients.FirstOrDefaultAsync(c => c.ClientCode == value);
            return Json(client);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ValueMapperForClientId(int id)
        {
            var client = await this.Clients.FirstOrDefaultAsync(c => c.ClientID == id);
            return Json(client);
        }

        protected IQueryable<Client> Clients => _clientService.QueryableList;

        private async Task<DetailPageViewModel<ClientDetailViewModel>> PrepareEditScreen(IQueryable<Client> clients, int id)
        {
            var viewModel = new DetailPageViewModel<ClientDetailViewModel>();
            viewModel.Detail = await _clientViewModelService.CreateViewModelForDetailScreen(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddSharedSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                viewModel.PageActions = await GetMorePageActions(viewModel);

                //do not allow add if user entity filter type is client
                //user won't be able to access new record
                viewModel.CanAddRecord = await CanAddRecord();

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.PrintScreenUrl += $"/{id}";
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;

                var setting = await _settings.GetSetting();
                if (setting.IsShowCustomFieldOn)
                {
                    viewModel.Detail.SysCustomFieldSettings = await _clientService.GetCustomFields();
                }
            }
            return viewModel;
        }

        /// <summary>
        /// Additional page nav actions
        /// </summary>
        /// <param name="pagePermission"></param>
        /// <returns></returns>
        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<ClientDetailViewModel> pagePermission)
        {
            var pageActions = new List<DetailPageAction>();
            var ownerLabel = (await _settings.GetSetting()).LabelOwner;

            //do not allow copy if user entity filter type is owner
            if (pagePermission.CanEditRecord && !pagePermission.CanEditRemarksOnly && User.GetEntityFilterType() != CPiEntityType.Owner) {
                pageActions.Add(new DetailPageAction { Url = Url.Action(nameof(SyncToOwnerPrompt)), Label = $"Synchronize with {ownerLabel}", IsPopup = true, IconClass = "fa-sync-alt", ControlId = "clientSyncToOwner", IsPageNav = true });

                var hasOwner = await _ownerService.QueryableList.AnyAsync(c => c.OwnerCode == pagePermission.Detail.ClientCode);
                if (!hasOwner && pagePermission.CanAddRecord)
                    pageActions.Add(new DetailPageAction {Label = $"Copy To {ownerLabel}", IconClass = "fa-copy", ControlId = "clientAddToOwner" });
            }
            return pageActions;
        }

        private async Task<DetailPageViewModel<ClientDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<ClientDetailViewModel>();
            viewModel.Detail = new ClientDetailViewModel();

            //default
            viewModel.Detail.ShowCostToExpiration = true;

            viewModel.AddSharedSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            var setting = await _settings.GetSetting();
            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _clientService.GetCustomFields();
            }
            return viewModel;
        }

        private async Task<bool> CanAddRecord()
        {
            //do not allow add if user entity filter type is client
            //user won't be able to access new record
            return (await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded &&
                User.GetEntityFilterType() != CPiEntityType.Client;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Clients, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientListWithDefaultPatAttorneys(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clients = Clients.Where(c => (bool)c.IsActive);
            clients = clients.BuildCriteria(property, text, filterType, requiredRelation).OrderBy(property);
            var list = await clients.Select(c => new
            {
                c.ClientID,
                c.ClientCode,
                c.ClientName,
                Attorney1ID = c.PatAttorney1ID,
                Attorney1Code = c.PatDefaultAtty1.AttorneyCode,
                Attorney2ID = c.PatAttorney2ID,
                Attorney2Code = c.PatDefaultAtty2.AttorneyCode,
                Attorney3ID = c.PatAttorney3ID,
                Attorney3Code = c.PatDefaultAtty3.AttorneyCode,
                Attorney4ID = c.PatAttorney4ID,
                Attorney4Code = c.PatDefaultAtty4.AttorneyCode,
                Attorney5ID = c.PatAttorney5ID,
                Attorney5Code = c.PatDefaultAtty5.AttorneyCode,
            }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetClientListWithDefaultTmkAttorneys(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clients = Clients.Where(c => (bool)c.IsActive);
            clients = clients.BuildCriteria(property, text, filterType, requiredRelation).OrderBy(property);
            var list = await clients.Select(c => new
            {
                c.ClientID,
                c.ClientCode,
                c.ClientName,
                Attorney1ID = c.TmkAttorney1ID,
                Attorney1Code = c.TmkDefaultAtty1.AttorneyCode,
                Attorney2ID = c.TmkAttorney2ID,
                Attorney2Code = c.TmkDefaultAtty2.AttorneyCode,
                Attorney3ID = c.TmkAttorney3ID,
                Attorney3Code = c.TmkDefaultAtty3.AttorneyCode,
                Attorney4ID = c.TmkAttorney4ID,
                Attorney4Code = c.TmkDefaultAtty4.AttorneyCode,
                Attorney5ID = c.TmkAttorney5ID,
                Attorney5Code = c.TmkDefaultAtty5.AttorneyCode
            }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clients = Clients.Where(c => (bool)c.IsActive);

            return await GetPicklistData(clients, request, property, text, filterType, new string[] { "ClientID", "ClientCode", "ClientName" }, requiredRelation);
            ////requiredRelation won't work if already projected to viewmodel
            //return await GetPicklistData(Clients.ProjectTo<ClientListViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetContactList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clientContacts = _clientService.ChildService.QueryableList.Where(w => Clients.Any(a => a.ClientID == w.ClientID));
            IQueryable<ContactListViewModel> contacts;

            if (property.ToUpper() == "CONTACTNAME")
                contacts = clientContacts.Select(s => new ContactListViewModel { ContactName = s.Contact.ContactName });
            else
                contacts = clientContacts.Select(s => new ContactListViewModel { Contact = s.Contact.Contact, ContactName = s.Contact.ContactName });

            contacts = contacts.Distinct().OrderBy(property).BuildCriteria(property, text, filterType, requiredRelation);
            return await GetPicklistData(contacts, request);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var countries = _countryLookupService.Countries
                                    .Where(w => Clients.Any(a => a.Country == w.Country))
                                    .Distinct().OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            return await GetPicklistData(countries, request);
        }

        public async Task<IActionResult> GetPOCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var countries = _countryLookupService.Countries
                                    .Where(w => Clients.Any(a => a.POCountry == w.Country))
                                    .Distinct().OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            return await GetPicklistData(countries, request);
        }

        public async Task<IActionResult> GetPatDefaultAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var patDefaultAttorneys = _attorneyService.QueryableList.Where(a => Clients.Any(c => c.PatAttorney1ID == a.AttorneyID || c.PatAttorney2ID == a.AttorneyID || c.PatAttorney3ID == a.AttorneyID || c.PatAttorney4ID == a.AttorneyID || c.PatAttorney5ID == a.AttorneyID));

            IQueryable<AttorneyListViewModel> attorneys;
            if (property.ToUpper() == "ATTORNEYNAME")
                attorneys = patDefaultAttorneys.Select(s => new AttorneyListViewModel { AttorneyName = s.AttorneyName });
            else
                attorneys = patDefaultAttorneys.Select(s => new AttorneyListViewModel { AttorneyID = s.AttorneyID, AttorneyCode = s.AttorneyCode, AttorneyName = s.AttorneyName });

            attorneys = attorneys.Distinct().OrderBy(property).BuildCriteria(property, text, filterType);
            return await GetPicklistData(attorneys, request);
        }

        public async Task<IActionResult> GetTmkDefaultAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var tmkDefaultAttorneys = _attorneyService.QueryableList.Where(a => Clients.Any(c => c.TmkAttorney1ID == a.AttorneyID || c.TmkAttorney2ID == a.AttorneyID || c.TmkAttorney3ID == a.AttorneyID || c.TmkAttorney4ID == a.AttorneyID || c.TmkAttorney5ID == a.AttorneyID));

            IQueryable<AttorneyListViewModel> attorneys;
            if (property.ToUpper() == "ATTORNEYNAME")
                attorneys = tmkDefaultAttorneys.Select(s => new AttorneyListViewModel { AttorneyName = s.AttorneyName });
            else
                attorneys = tmkDefaultAttorneys.Select(s => new AttorneyListViewModel { AttorneyID = s.AttorneyID, AttorneyCode = s.AttorneyCode, AttorneyName = s.AttorneyName });

            attorneys = attorneys.Distinct().OrderBy(property).BuildCriteria(property, text, filterType);
            return await GetPicklistData(attorneys, request);
        }

        public async Task<IActionResult> GetPatDefaultAttorney(int clientId)
        {
            var client = _clientService.QueryableList.Where(c => c.ClientID == clientId);
            var list = await client.Select(c => new { c.PatAttorney1ID, c.PatAttorney2ID, c.PatAttorney3ID, c.PatAttorney4ID, c.PatAttorney5ID }).ToListAsync();

            return Json(list);
        }

        public async Task<IActionResult> GetClearanceClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clients = _clientService.ClearanceQueryableList.Where(c => (bool)c.IsActive);

            return await GetPicklistData(clients, request, property, text, filterType, new string[] { "ClientID", "ClientCode", "ClientName" }, requiredRelation);
            ////requiredRelation won't work if already projected to viewmodel
            //return await GetPicklistData(Clients.ProjectTo<ClientListViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetDMSClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clients = Clients.Where(c => (bool)c.IsActive && (bool)c.UseInDMS);
            return await GetPicklistData(clients, request, property, text, filterType, new string[] { "ClientID", "ClientCode", "ClientName" }, requiredRelation);            
        }

    }
}