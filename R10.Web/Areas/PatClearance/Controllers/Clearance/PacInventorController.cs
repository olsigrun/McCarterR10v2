using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.PatClearance;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.PatClearance.ViewModels;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacInventorController : BaseController
    {
        private readonly IPacInventorService _pacInventorService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<PacSetting> _pacSettings;
        private readonly IPacClearanceService _pacClearanceService;
        private readonly IAuthorizationService _authService;

        public PacInventorController(
                IPacInventorService pacInventorService,
                IStringLocalizer<SharedResource> localizer,
                IMapper mapper,
                ISystemSettings<PacSetting> pacSettings,
                IPacClearanceService pacClearanceService,
                IAuthorizationService authService
                )
        {
            _pacInventorService = pacInventorService;
            _localizer = localizer;
            _mapper = mapper;
            _pacSettings = pacSettings;
            _pacClearanceService = pacClearanceService;
            _authService = authService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _pacInventorService.QueryableListWithEntityFilter.Where(d => d.PacId == parentId).OrderBy(o => o.OrderOfEntry)
                                    .ProjectTo<ClearanceInventorViewModel>().ToListAsync();

            bool isUserReviewer = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.Reviewer)).Succeeded;
            bool isModifyUser = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded;

            //ONLY REVIEWERS OR MODIFY USERS CAN UPDATE INVENTOR NAME            
            result.ForEach(vm => vm.CanModifyName = isUserReviewer || isModifyUser);
            result.ForEach(vm => vm.CanModifyInitials = isUserReviewer || isModifyUser);

            //only ivnentor himself can see his own inventor record or patent aux modify user;
            var userInventorId = await _pacClearanceService.GetUserInventorId();
            var isPatAuxModifyUser = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded;
            result.ForEach(vm => vm.CanLookup = (vm.InventorID == userInventorId || isPatAuxModifyUser));

            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IEnumerable<ClearanceInventorViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<ClearanceInventorViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<ClearanceInventorViewModel> deleted)
        {

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                
                if (updated.Any())
                {
                    foreach (var item in updated)
                    {
                        //CLEAR INITIALS AND DATE WHEN INVENTION NAME IS CHANGED
                        if (item.InventorDetail.InventorID != item.OldInventorID)
                        {
                            item.Initial = string.Empty;
                            item.InitialDate = null;
                        }
                    }
                }

                await _pacInventorService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PacInventor>>(updated),
                    _mapper.Map<List<PacInventor>>(added),
                    _mapper.Map<List<PacInventor>>(deleted)
                    );
                
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Inventor has been saved successfully."].ToString() :
                    _localizer["Inventors have been saved successfully."].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] ClearanceInventorViewModel deleted)
        {
            if (deleted.InventorID > 0)
            {
                await _pacInventorService.Update(deleted.PacId, User.GetUserName(), new List<PacInventor>(), new List<PacInventor>(), 
                                                            new List<PacInventor>() { _mapper.Map<PacInventor>(deleted) });
                return Ok(new { success = _localizer["Inventor has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GridReorder(int id, int newIndex)
        {
            await _pacInventorService.Reorder(id, User.GetUserName(), newIndex);
            
            return Ok(new { success = _localizer["Inventor has been updated successfully."].ToString() });
        }

        private IQueryable<PatInventorListViewModel> Inventors => _pacInventorService.QueryableListWithEntityFilter
                                                                    .Select(s => new PatInventorListViewModel
                                                                    {
                                                                        InventorID = s.PatInventor.InventorID,
                                                                        Inventor = s.PatInventor.Inventor,
                                                                        FirstName = s.PatInventor.FirstName,
                                                                        LastName = s.PatInventor.LastName,
                                                                        MiddleInitial = s.PatInventor.MiddleInitial
                                                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFilteredInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors.Distinct(), request, property, text, filterType, new string[] { "InventorID", "Inventor" }, requiredRelation);
        }

        //UNFILTERED PAT INVENTORS LIST
        public async Task<IActionResult> GetInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_pacInventorService.PatInventors.ProjectTo<PatInventorListViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

    }
}