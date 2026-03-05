using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Security;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSRelatedPatentController : BaseController
    {
        private readonly IChildEntityService<Disclosure, InventionRelatedDisclosure> _relInventionService;
        private readonly IInventionService _inventionService;
        private readonly ICountryApplicationService _applicationService;
        //private readonly IMapper _mapper;
        //private readonly IStringLocalizer<SharedResource> _localizer;

        public DMSRelatedPatentController(
                IChildEntityService<Disclosure, InventionRelatedDisclosure> relInventionService,
                IInventionService inventionService,
                ICountryApplicationService applicationService
                //IMapper mapper,
                //IStringLocalizer<SharedResource> localizer
                )
        {
            _relInventionService = relInventionService;
            _inventionService = inventionService;
            _applicationService = applicationService;

            //_mapper = mapper;
            //_localizer = localizer;
        }

        public async Task<IActionResult> GridReadInvention([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _relInventionService.QueryableList.Where(rel => rel.DMSId == dmsId).ProjectTo<DisclosureRelatedInventionViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GridReadApplication([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var invIds = await _relInventionService.QueryableList.Where(rel => rel.DMSId == dmsId).Select (rel => rel.InvId).ToListAsync();
            var result = await _applicationService.CountryApplications.Where(c => invIds.Contains(c.InvId)).ProjectTo<DisclosureRelatedApplicationViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetPicklistDataInv([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventions = _relInventionService.QueryableList.Select(ri => ri.Invention);
            return await GetPicklistData(inventions, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetPicklistDataApp([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventions = _relInventionService.QueryableList.Select(ri => ri.Invention);
            var applications = _applicationService.CountryApplications.Where(a => inventions.Any(i => i.InvId == a.InvId));

            return await GetPicklistData(applications, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var countries = _applicationService.PatCountries;
            var inventions = _relInventionService.QueryableList.Select(ri => ri.Invention);
            var applications = _applicationService.CountryApplications.Where(a => inventions.Any(i => i.InvId == a.InvId));

            countries = countries.Where(c => applications.Any(a => a.Country == c.Country));

            // note: GetPicklistData selects 'Distinct' which might not be efficient for large datasets
            return await GetPicklistData(countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }), request, property, text, filterType, requiredRelation, false);
        }


        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var attorneys = _applicationService.Attorneys;
            var inventions = _relInventionService.QueryableList.Select(ri => ri.Invention);
            attorneys = attorneys.Where(a => inventions.Any(i => i.Attorney1ID == a.AttorneyID || i.Attorney2ID == a.AttorneyID || i.Attorney3ID == a.AttorneyID));
            return await GetPicklistData(attorneys.Select(s => new AttorneyListViewModel { AttorneyID = s.AttorneyID, AttorneyCode = s.AttorneyCode, AttorneyName = s.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetOwnerList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var owners = _relInventionService.QueryableList.Select(ri => new OwnerListViewModel { OwnerID = ri.Invention.Owners.FirstOrDefault().Owner.OwnerID, OwnerCode = ri.Invention.Owners.FirstOrDefault().Owner.OwnerCode, OwnerName = ri.Invention.Owners.FirstOrDefault().Owner.OwnerName });
            return await GetPicklistData(owners, request, property, text, filterType, requiredRelation, false);
        }

       
    }
}
