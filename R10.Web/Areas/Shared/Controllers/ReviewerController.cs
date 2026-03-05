using R10.Web.Helpers;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class ReviewerController : BaseController
    {
        private readonly IDMSEntityReviewerService _reviewerSettingService;
        private readonly IContactPersonService _contactPersonService;
        private readonly IPatInventorService _inventorService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;

        public ReviewerController(
            IDMSEntityReviewerService reviewerSettingService,
            IContactPersonService contactPersonService,
            IPatInventorService inventorService,
            IStringLocalizer<SharedResource> localizer,
            IMapper mapper)
        {
            _reviewerSettingService = reviewerSettingService;
            _contactPersonService = contactPersonService;
            _inventorService = inventorService;
            _localizer = localizer;
            _mapper = mapper;
        }

        public async Task<IActionResult> ReviewerRead([DataSourceRequest] DataSourceRequest request, int parentId, CPiEntityType entityType)
        {
            var result = _reviewerSettingService.QueryableList.Where(r => r.EntityType == entityType && r.EntityId == parentId);

            if (request.Sorts != null && request.Sorts.Any())
            {
                //sort by Reviewer Type
                var sortDescriptor = request.Sorts.FirstOrDefault(s => s.Member == "ReviewerType");
                if (sortDescriptor != null)
                {
                    if (sortDescriptor.SortDirection == ListSortDirection.Ascending)
                        result = result.OrderBy(r => r.ReviewerType.ToString());
                    else
                        result = result.OrderByDescending(r => r.ReviewerType.ToString());

                    request.Sorts.Remove(sortDescriptor);
                }

                //sort by Reviewer Name
                sortDescriptor = request.Sorts.FirstOrDefault(s => s.Member == "Reviewer");
                if (sortDescriptor != null)
                {
                    if (sortDescriptor.SortDirection == ListSortDirection.Ascending)
                        result = result.OrderBy(r => r.ReviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.Contact.ContactName);
                    else
                        result = result.OrderByDescending(r => r.ReviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.Contact.ContactName);

                    request.Sorts.Remove(sortDescriptor);
                }
            }
            else
                result = result.OrderBy(d => d.OrderOfEntry);

            return Json((await result.ProjectTo<DMSReviewerViewModel>().ToListAsync()).ToDataSourceResult(request));
        }


        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ReviewersUpdate(int parentId, CPiEntityType entityType, 
            [Bind(Prefix = "updated")]IEnumerable<DMSReviewerViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<DMSReviewerViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<DMSReviewerViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _reviewerSettingService.Update(parentId, entityType, User.GetUserName(),
                    _mapper.Map<List<DMSEntityReviewer>>(updated),
                    _mapper.Map<List<DMSEntityReviewer>>(added),
                    _mapper.Map<List<DMSEntityReviewer>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Reviewer has been saved successfully."].ToString() :
                    _localizer["Reviewers have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ReviewerDelete([Bind(Prefix = "deleted")] DMSReviewerViewModel deleted)
        {
            if (deleted.DMSReviewerId > 0)
            {
                await _reviewerSettingService.Update(deleted.EntityId, deleted.EntityType, User.GetUserName(), new List<DMSEntityReviewer>(), new List<DMSEntityReviewer>(), new List<DMSEntityReviewer>() { _mapper.Map<DMSEntityReviewer>(deleted) });
                return Ok(new { success = _localizer["Reviewer has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridReorder([DataSourceRequest] DataSourceRequest request, int id, int newIndex)
        {
            await _reviewerSettingService.Reorder(id, User.GetUserName(), newIndex);
            return Ok(new { success = _localizer["Attorney has been updated successfully."].ToString() });
        }

        public async Task<IActionResult> GetReviewerList([DataSourceRequest] DataSourceRequest request, string property, CPiEntityType reviewerType, string text, FilterType filterType, string requiredRelation = "")
        {
            if (reviewerType == CPiEntityType.Inventor)
                return await GetPicklistData(_inventorService.QueryableList.ProjectTo<DMSReviewerLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
            else
                return await GetPicklistData(_contactPersonService.QueryableList.ProjectTo<DMSReviewerLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }
    }
}